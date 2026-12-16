// 하차벨 중계 서버. 앱 대신 서울 버스와 지하철 API를 부르고, 받아 둔 응답을 여러 승객에게 나눠 줌.
// 기준: docs/requirements.md 5-2절(R1~R9, 오류 상태, 받아 둔 응답의 규칙).
// 불변식: 인증키는 환경 변수에서만 읽고 응답, 로그, 오류 글에 넣지 않음. 응답 본문은 원 API의 JSON 꼴.
// 실행: DATA_GO_KR_KEY_ENCODED, SEOUL_OPENAPI_KEY, SEOUL_SUBWAY_KEY를 둔 채 `go run .`(implementation/server/README.md).
package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net/http"
	"net/url"
	"os"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"
	"unicode/utf8"
)

type config struct {
	busBase, stopBase        string
	posBase                  string
	listBase, liveBase       string
	busKey, listKey, liveKey string
}

// 받아 두는 초. 5-2절 표의 "받아 두는 초" 칸. 환경 변수 TTL_R1~TTL_R9(초)로 덮어씀.
var defaultTTL = map[string]time.Duration{
	"R1": 86400 * time.Second, "R2": 86400 * time.Second, "R3": 86400 * time.Second,
	"R4": 30 * time.Second, "R5": 30 * time.Second,
	"R6": 86400 * time.Second, "R7": 86400 * time.Second, "R8": 30 * time.Second,
	"R9": 30 * time.Second,
}

var subwayLines = []string{"01호선", "02호선", "03호선", "04호선", "05호선", "06호선", "07호선", "08호선", "09호선"}

type entry struct {
	val any
	at  time.Time
}

type call struct {
	wg    sync.WaitGroup
	val   any
	at    time.Time
	state string
	err   error
}

type relay struct {
	cfg    *config
	client *http.Client
	secret []string
	logger *log.Logger
	now    func() time.Time

	mu       sync.Mutex
	cache    map[string]entry
	inflight map[string]*call
	day      string
	used     map[string]int
}

var (
	errUpstream = errors.New("upstream failed")
	errLimit    = errors.New("daily call line reached")
)

// 하루 원 호출을 세는 단위. 버스는 오퍼레이션마다 하루 1,000, 지하철 실시간 키는 R4와 R5를 함께 셈(docs/requirements.md 5-1절, SR-56).
// 역 목록 키의 한도는 미확인이라 1,000으로 둔 가정.
var budgetOf = map[string]string{
	"getBusRouteList": "BUS_ROUTES", "getStaionByRoute": "BUS_STATIONS",
	"getStationByName": "BUS_STOP_NAME", "getStationByUid": "BUS_STOP_UID",
	"getBusPosByRtid":           "BUS_POS",
	"SearchSTNBySubwayLineInfo": "SUBWAY_LIST",
	"realtimePosition":          "SUBWAY_LIVE", "realtimeStationArrival": "SUBWAY_LIVE",
}

// 하루의 셈은 한국 시각 0시에 다시 시작(SR-56의 가정). distroless 이미지에 시간대 자료가 없어 고정 +9시간.
var kst = time.FixedZone("KST", 9*3600)

// line은 SR-56의 선. 한도(LIMIT_<단위>, 기본 1,000)의 95%. LINE_<단위>가 있으면 그 값(시험용).
func line(budget string) int {
	if v, err := strconv.Atoi(os.Getenv("LINE_" + budget)); err == nil && v >= 0 {
		return v
	}
	limit := 1000
	if v, err := strconv.Atoi(os.Getenv("LIMIT_" + budget)); err == nil && v > 0 {
		limit = v
	}
	return limit * 95 / 100
}

// take는 그날의 원 호출 하나를 셈. 선에 닿았으면 false.
func (r *relay) take(budget string) (int, bool) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if d := r.now().In(kst).Format("2006-01-02"); d != r.day {
		r.day, r.used = d, map[string]int{}
	}
	if r.used[budget] >= line(budget) {
		return r.used[budget], false
	}
	r.used[budget]++
	return r.used[budget], true
}

func (r *relay) ttl(name string) time.Duration {
	if v := os.Getenv("TTL_" + name); v != "" {
		if sec, err := strconv.Atoi(v); err == nil && sec >= 0 {
			return time.Duration(sec) * time.Second
		}
	}
	return defaultTTL[name]
}

func (r *relay) logJSON(fields map[string]any) {
	fields["t"] = r.now().Format(time.RFC3339Nano)
	b, _ := json.Marshal(fields)
	r.logger.Println(r.scrub(string(b)))
}

func (r *relay) scrub(s string) string {
	for _, k := range r.secret {
		s = strings.ReplaceAll(s, k, "<KEY>")
	}
	return s
}

// cached는 같은 키의 동시 요청을 load 한 번으로 묶음(singleflight). 받아 두는 초 안이면 load를 부르지 않음.
// load가 실패하면 묵은 응답이 있을 때 그것을 줌(5-2절 "받아 둔 응답이 있으면 원 API가 실패해도 200").
func (r *relay) cached(key string, ttl time.Duration, load func() (any, error)) (any, time.Time, string, error) {
	r.mu.Lock()
	old, have := r.cache[key]
	if have && r.now().Sub(old.at) < ttl {
		r.mu.Unlock()
		return old.val, old.at, "HIT", nil
	}
	if c, ok := r.inflight[key]; ok {
		r.mu.Unlock()
		c.wg.Wait()
		state := "SHARED"
		if c.state == "STALE" {
			state = "STALE"
		}
		return c.val, c.at, state, c.err
	}
	c := &call{}
	c.wg.Add(1)
	r.inflight[key] = c
	r.mu.Unlock()

	v, err := load()

	r.mu.Lock()
	delete(r.inflight, key)
	switch {
	case err == nil:
		e := entry{val: v, at: r.now()}
		r.cache[key] = e
		c.val, c.at, c.state = e.val, e.at, "MISS"
	case have:
		c.val, c.at, c.state = old.val, old.at, "STALE"
	default:
		c.err, c.state = err, "MISS"
	}
	r.mu.Unlock()
	c.wg.Done()
	return c.val, c.at, c.state, c.err
}

// upstream은 원 API를 한 번 부르고 ok가 받아들인 본문만 돌려줌. 로그 한 줄이 원 호출 하나.
func (r *relay) upstream(op, query, target string, ok func([]byte) bool) ([]byte, error) {
	budget := budgetOf[op]
	n, ok2 := r.take(budget)
	if !ok2 {
		r.logJSON(map[string]any{"kind": "limit", "op": op, "query": query, "budget": budget, "used": n, "line": line(budget)})
		return nil, errLimit
	}
	start := r.now()
	fields := map[string]any{"kind": "upstream", "op": op, "query": query, "budget": budget, "used": n}
	// 원 API를 부르는 문맥은 요청한 승객과 떼어 둠. 먼저 온 승객이 끊어도 함께 기다리는 승객은 응답을 받음.
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, target, nil)
	var resp *http.Response
	if err == nil {
		resp, err = r.client.Do(req)
	}
	if err != nil {
		// url.Error는 주소(인증키 포함)를 글에 넣으므로 원인만 남김.
		var ue *url.Error
		if errors.As(err, &ue) {
			err = ue.Err
		}
		fields["error"] = err.Error()
		fields["ms"] = r.now().Sub(start).Milliseconds()
		r.logJSON(fields)
		return nil, errUpstream
	}
	defer resp.Body.Close()
	body, err := io.ReadAll(io.LimitReader(resp.Body, 8<<20))
	good := err == nil && resp.StatusCode == http.StatusOK && ok(body)
	fields["status"] = resp.StatusCode
	fields["bytes"] = len(body)
	fields["accepted"] = good
	fields["ms"] = r.now().Sub(start).Milliseconds()
	r.logJSON(fields)
	if !good {
		return nil, errUpstream
	}
	return []byte(r.scrub(string(body))), nil
}

// 받아들일 응답. 버스 headerCd 0 정상, 4 결과 없음. 지하철 INFO-000 정상, INFO-200 결과 없음.
// 그 밖(키 오류, 한도 초과)은 실패로 보고 받아 두지 않음.
func busOK(b []byte) bool {
	var v struct {
		MsgHeader struct{ HeaderCd string } `json:"msgHeader"`
	}
	return json.Unmarshal(b, &v) == nil && (v.MsgHeader.HeaderCd == "0" || v.MsgHeader.HeaderCd == "4")
}

func listOK(b []byte) bool {
	var v struct {
		List *struct {
			RESULT struct{ CODE string }
		} `json:"SearchSTNBySubwayLineInfo"`
		RESULT *struct{ CODE string }
	}
	if json.Unmarshal(b, &v) != nil {
		return false
	}
	if v.List != nil {
		return v.List.RESULT.CODE == "INFO-000"
	}
	return v.RESULT != nil && v.RESULT.CODE == "INFO-200"
}

func liveOK(b []byte) bool {
	var v struct {
		ErrorMessage *struct{ Code string } `json:"errorMessage"`
		Code         string                 `json:"code"`
	}
	if json.Unmarshal(b, &v) != nil {
		return false
	}
	code := v.Code
	if v.ErrorMessage != nil {
		code = v.ErrorMessage.Code
	}
	return code == "INFO-000" || code == "INFO-200"
}

// ---- R1, R2: 버스

type busRoute struct {
	id, name  string
	routeType int
	raw       json.RawMessage
}

type busList struct {
	routes []busRoute
	ids    map[string]bool
}

// 서울 버스 노선 전부. strSrch는 든 글자로 거르므로 0~9로 10번 부르면 노선 전부가 모임(5-2절 R1).
func (r *relay) busRoutes() (*busList, time.Time, string, error) {
	v, at, state, err := r.cached("bus:list", r.ttl("R1"), func() (any, error) {
		list := &busList{ids: map[string]bool{}}
		for d := 0; d <= 9; d++ {
			q := strconv.Itoa(d)
			b, err := r.upstream("getBusRouteList", "strSrch="+q,
				r.cfg.busBase+"/getBusRouteList?serviceKey="+r.cfg.busKey+"&strSrch="+q+"&resultType=json", busOK)
			if err != nil {
				return nil, err
			}
			var body struct {
				MsgBody *struct{ ItemList []json.RawMessage } `json:"msgBody"`
			}
			if json.Unmarshal(b, &body) != nil {
				return nil, errUpstream
			}
			if body.MsgBody == nil {
				continue
			}
			for _, raw := range body.MsgBody.ItemList {
				var it struct{ BusRouteId, BusRouteNm, RouteType string }
				if json.Unmarshal(raw, &it) != nil || it.BusRouteId == "" || list.ids[it.BusRouteId] {
					continue
				}
				list.ids[it.BusRouteId] = true
				rt, _ := strconv.Atoi(it.RouteType)
				list.routes = append(list.routes, busRoute{id: it.BusRouteId, name: it.BusRouteNm, routeType: rt, raw: raw})
			}
		}
		if len(list.routes) == 0 {
			return nil, errUpstream
		}
		// 원 API의 차례: routeType(숫자) 다음 busRouteNm. 2026-12-15 "N" 찾기 28행의 원 응답에서 맞춘 차례.
		sort.SliceStable(list.routes, func(i, j int) bool {
			a, b := list.routes[i], list.routes[j]
			if a.routeType != b.routeType {
				return a.routeType < b.routeType
			}
			return a.name < b.name
		})
		return list, nil
	})
	if err != nil {
		return nil, at, state, err
	}
	return v.(*busList), at, state, nil
}

func busBody(items []json.RawMessage) []byte {
	cd, msg := "0", "정상적으로 처리되었습니다."
	if len(items) == 0 {
		cd, msg = "4", "결과가 없습니다."
		items = []json.RawMessage{}
	}
	b, _ := json.Marshal(map[string]any{
		"msgHeader": map[string]any{"headerCd": cd, "headerMsg": msg, "itemCount": 0},
		"msgBody":   map[string]any{"itemList": items},
	})
	return b
}

func (r *relay) routesHandler(q url.Values) result {
	number := strings.TrimSpace(q.Get("number"))
	if number == "" {
		return errResult(http.StatusBadRequest)
	}
	list, at, state, err := r.busRoutes()
	if err != nil {
		return failResult(err)
	}
	var items []json.RawMessage
	for _, rt := range list.routes {
		if strings.Contains(rt.name, number) {
			items = append(items, rt.raw)
		}
	}
	return result{status: http.StatusOK, body: busBody(items), at: at, ttl: r.ttl("R1"), state: state}
}

func (r *relay) stationsHandler(q url.Values) result {
	id := strings.TrimSpace(q.Get("routeId"))
	if id == "" {
		return errResult(http.StatusBadRequest)
	}
	list, _, _, err := r.busRoutes()
	if err != nil {
		return failResult(err)
	}
	if !list.ids[id] {
		return errResult(http.StatusNotFound)
	}
	return r.passthrough("bus:st:"+id, "R2", func() ([]byte, error) {
		return r.upstream("getStaionByRoute", "busRouteId="+id,
			r.cfg.busBase+"/getStaionByRoute?serviceKey="+r.cfg.busKey+"&busRouteId="+url.QueryEscape(id)+"&resultType=json", busOK)
	})
}

// ---- R9: 노선의 버스 위치

// 행의 sectOrd는 그 버스가 마지막으로 지난 정류장의 R2 seq이고 lastStnId는 그 정류장의 station.
// stopFlag "1"이면 그 정류장에 서 있음. 2026-12-16 09:12 470 원 응답 24대 모두 sectOrd가 lastStnId의 seq와 같음
// (scratchpad/s7t2). nextStId는 다음 정류장이 아니라 몇 정류장 뒤를 가리키는 행이 있어 쓰지 않음.
func (r *relay) busPositionsHandler(q url.Values) result {
	id := strings.TrimSpace(q.Get("routeId"))
	if id == "" {
		return errResult(http.StatusBadRequest)
	}
	list, _, _, err := r.busRoutes()
	if err != nil {
		return failResult(err)
	}
	if !list.ids[id] {
		return errResult(http.StatusNotFound)
	}
	return r.passthrough("bus:pos:"+id, "R9", func() ([]byte, error) {
		return r.upstream("getBusPosByRtid", "busRouteId="+id,
			r.cfg.posBase+"/getBusPosByRtid?serviceKey="+r.cfg.busKey+"&busRouteId="+url.QueryEscape(id)+"&resultType=json", busOK)
	})
}

// ---- R6, R7, R8: 버스 정류장

// R7, R8로 부를 수 없는 행(arsId "0")은 뺌. 2026-12-16 "역" 2,703행 가운데 260행(5-2절 R6).
type stopRow struct {
	name string
	raw  json.RawMessage
}

func (r *relay) stopsByName(name string) ([]stopRow, time.Time, string, error) {
	v, at, state, err := r.cached("bus:name:"+name, r.ttl("R6"), func() (any, error) {
		b, err := r.upstream("getStationByName", "stSrch="+name,
			r.cfg.stopBase+"/getStationByName?serviceKey="+r.cfg.busKey+"&stSrch="+url.QueryEscape(name)+"&resultType=json", busOK)
		if err != nil {
			return nil, err
		}
		var body struct {
			MsgBody *struct{ ItemList []json.RawMessage } `json:"msgBody"`
		}
		if json.Unmarshal(b, &body) != nil {
			return nil, errUpstream
		}
		rows := []stopRow{}
		if body.MsgBody != nil {
			for _, raw := range body.MsgBody.ItemList {
				var it struct{ StNm, ArsId string }
				if json.Unmarshal(raw, &it) == nil && it.ArsId != "0" && it.ArsId != "" {
					rows = append(rows, stopRow{name: it.StNm, raw: raw})
				}
			}
		}
		return rows, nil
	})
	if err != nil {
		return nil, at, state, err
	}
	return v.([]stopRow), at, state, nil
}

// 원 API는 stNm에 글자가 든 행을 자르지 않고 모두 줌(5-2절 R6). 그래서 물음 글자를 품은 짧은 글자의
// 받아 둔 결과가 있으면 그 안에서 거르면 원 결과와 같음.
func (r *relay) stopsFromShorter(name string) ([]stopRow, time.Time, bool) {
	r.mu.Lock()
	defer r.mu.Unlock()
	best, bestLen := entry{}, 0
	for k, e := range r.cache {
		q, ok := strings.CutPrefix(k, "bus:name:")
		if !ok || q == name || !strings.Contains(name, q) || r.now().Sub(e.at) >= r.ttl("R6") {
			continue
		}
		if n := len(q); n > bestLen {
			best, bestLen = e, n
		}
	}
	if bestLen == 0 {
		return nil, time.Time{}, false
	}
	return best.val.([]stopRow), best.at, true
}

func (r *relay) stopsHandler(q url.Values) result {
	name := strings.TrimSpace(q.Get("name"))
	if name == "" || utf8.RuneCountInString(name) < 2 {
		return errResult(http.StatusBadRequest)
	}
	rows, at, found := r.stopsFromShorter(name)
	state := "HIT"
	if !found {
		var err error
		if rows, at, state, err = r.stopsByName(name); err != nil {
			return failResult(err)
		}
	}
	var items []json.RawMessage
	for _, row := range rows {
		if strings.Contains(row.name, name) {
			items = append(items, row.raw)
		}
	}
	return result{status: http.StatusOK, body: busBody(items), at: at, ttl: r.ttl("R6"), state: state}
}

var arsIDPattern = regexp.MustCompile(`^[0-9]{5}$`)

// R7이 하루 받아 두는 칸. 도착 칸은 30초면 묵어 R7에 남기지 않음(5-2절 R7).
var stopRouteFields = []string{"busRouteId", "rtNm", "adirection", "staOrd", "routeType", "stNm", "arsId"}

func stopRoutesBody(uid []byte) []byte {
	var body struct {
		MsgHeader json.RawMessage `json:"msgHeader"`
		MsgBody   *struct {
			ItemList []map[string]json.RawMessage `json:"itemList"`
		} `json:"msgBody"`
	}
	if json.Unmarshal(uid, &body) != nil {
		return uid
	}
	items := []map[string]json.RawMessage{}
	if body.MsgBody != nil {
		for _, it := range body.MsgBody.ItemList {
			kept := map[string]json.RawMessage{}
			for _, f := range stopRouteFields {
				if v, ok := it[f]; ok {
					kept[f] = v
				}
			}
			items = append(items, kept)
		}
	}
	b, _ := json.Marshal(map[string]any{"msgHeader": body.MsgHeader, "msgBody": map[string]any{"itemList": items}})
	return b
}

// stopArrivals는 R8의 원 호출. 받은 응답으로 같은 arsId의 R7도 채움(5-2절 R7 "R8이 같은 arsId로 부른 응답으로도 채움").
func (r *relay) stopArrivals(ars string) (any, time.Time, string, error) {
	return r.cached("bus:uid:"+ars, r.ttl("R8"), func() (any, error) {
		b, err := r.upstream("getStationByUid", "arsId="+ars,
			r.cfg.stopBase+"/getStationByUid?serviceKey="+r.cfg.busKey+"&arsId="+ars+"&resultType=json", busOK)
		if err != nil {
			return nil, err
		}
		r.mu.Lock()
		r.cache["bus:routes:"+ars] = entry{val: stopRoutesBody(b), at: r.now()}
		r.mu.Unlock()
		return b, nil
	})
}

func (r *relay) stopArrivalsHandler(q url.Values) result {
	ars := strings.TrimSpace(q.Get("arsId"))
	if !arsIDPattern.MatchString(ars) {
		return errResult(http.StatusBadRequest)
	}
	v, at, state, err := r.stopArrivals(ars)
	if err != nil {
		return failResult(err)
	}
	return result{status: http.StatusOK, body: v.([]byte), at: at, ttl: r.ttl("R8"), state: state}
}

func (r *relay) stopRoutesHandler(q url.Values) result {
	ars := strings.TrimSpace(q.Get("arsId"))
	if !arsIDPattern.MatchString(ars) {
		return errResult(http.StatusBadRequest)
	}
	v, at, state, err := r.cached("bus:routes:"+ars, r.ttl("R7"), func() (any, error) {
		b, _, _, err := r.stopArrivals(ars)
		if err != nil {
			return nil, err
		}
		return stopRoutesBody(b.([]byte)), nil
	})
	if err != nil {
		return failResult(err)
	}
	return result{status: http.StatusOK, body: v.([]byte), at: at, ttl: r.ttl("R7"), state: state}
}

// ---- R3, R4, R5: 지하철

type subwayStation struct {
	name, line string
	raw        json.RawMessage
}

type subwayList struct {
	stations []subwayStation
	plain    map[string]bool
	ids      map[string]map[string]bool
}

// 역 번호(FR_CODE)를 도착 정보의 statnId로. "736" → "1007000736", "P549" → "1005080549", "P157-1" → "1001801571".
// 앱 SubwayLine.statnId와 같은 규칙.
func statnID(line, code string) string {
	digits := strings.Map(func(c rune) rune {
		if c >= '0' && c <= '9' {
			return c
		}
		return -1
	}, code)
	pad := func(n int) string { return strings.Repeat("0", max(0, n-len(digits))) + digits }
	tail := pad(6)
	if strings.HasPrefix(code, "P") {
		prefix := "08"
		if strings.Contains(code, "-") {
			prefix = "80"
		}
		tail = prefix + pad(4)
	}
	return "100" + strings.TrimPrefix(strings.TrimSuffix(line, "호선"), "0") + tail
}

var subName = regexp.MustCompile(`\s*\(.*?\)`)

// 괄호 속 부역명을 뺀 이름(SR-29). "대흥(서강대앞)" → "대흥". 앱 SubwayAPI.plainName과 같은 규칙.
func plainName(s string) string { return strings.TrimSpace(subName.ReplaceAllString(s, "")) }

func (r *relay) subwayStations() (*subwayList, time.Time, string, error) {
	v, at, state, err := r.cached("subway:list", r.ttl("R3"), func() (any, error) {
		list := &subwayList{plain: map[string]bool{}, ids: map[string]map[string]bool{}}
		for _, line := range subwayLines {
			b, err := r.upstream("SearchSTNBySubwayLineInfo", "line="+line,
				r.cfg.listBase+"/"+url.PathEscape(r.cfg.listKey)+"/json/SearchSTNBySubwayLineInfo/1/1000/%20/%20/"+url.PathEscape(line), listOK)
			if err != nil {
				return nil, err
			}
			var body struct {
				List *struct{ Row []json.RawMessage } `json:"SearchSTNBySubwayLineInfo"`
			}
			if json.Unmarshal(b, &body) != nil {
				return nil, errUpstream
			}
			if body.List == nil {
				continue
			}
			for _, raw := range body.List.Row {
				var it struct{ STATION_NM, LINE_NUM, FR_CODE string }
				if json.Unmarshal(raw, &it) != nil {
					continue
				}
				list.stations = append(list.stations, subwayStation{name: it.STATION_NM, line: it.LINE_NUM, raw: raw})
				plain := plainName(it.STATION_NM)
				list.plain[plain] = true
				if it.FR_CODE != "" {
					if list.ids[plain] == nil {
						list.ids[plain] = map[string]bool{}
					}
					list.ids[plain][statnID(it.LINE_NUM, it.FR_CODE)] = true
				}
			}
		}
		if len(list.stations) == 0 {
			return nil, errUpstream
		}
		return list, nil
	})
	if err != nil {
		return nil, at, state, err
	}
	return v.(*subwayList), at, state, nil
}

func (r *relay) subwayStationsHandler(q url.Values) result {
	name, line := strings.TrimSpace(q.Get("name")), strings.TrimSpace(q.Get("line"))
	if name == "" && line == "" {
		return errResult(http.StatusBadRequest)
	}
	list, at, state, err := r.subwayStations()
	if err != nil {
		return failResult(err)
	}
	rows := []json.RawMessage{}
	for _, s := range list.stations {
		if (name == "" || strings.Contains(s.name, name)) && (line == "" || s.line == line) {
			rows = append(rows, s.raw)
		}
	}
	var b []byte
	if len(rows) == 0 {
		b, _ = json.Marshal(map[string]any{"RESULT": map[string]string{"CODE": "INFO-200", "MESSAGE": "해당하는 데이터가 없습니다."}})
	} else {
		b, _ = json.Marshal(map[string]any{"SearchSTNBySubwayLineInfo": map[string]any{
			"list_total_count": len(rows),
			"RESULT":           map[string]string{"CODE": "INFO-000", "MESSAGE": "정상 처리되었습니다"},
			"row":              rows,
		}})
	}
	return result{status: http.StatusOK, body: b, at: at, ttl: r.ttl("R3"), state: state}
}

func (r *relay) positionsHandler(q url.Values) result {
	line := strings.TrimSpace(q.Get("line"))
	if line == "" {
		return errResult(http.StatusBadRequest)
	}
	n, err := strconv.Atoi(strings.TrimSuffix(line, "호선"))
	if err != nil || n < 1 || n > 9 || line != strconv.Itoa(n)+"호선" {
		return errResult(http.StatusNotFound)
	}
	return r.passthrough("pos:"+line, "R4", func() ([]byte, error) {
		return r.upstream("realtimePosition", "line="+line,
			r.cfg.liveBase+"/"+url.PathEscape(r.cfg.liveKey)+"/json/realtimePosition/0/300/"+url.PathEscape(line), liveOK)
	})
}

type arrivalRow struct {
	plain   string
	statnID string
	raw     json.RawMessage
}

// 모든 역의 도착 정보. 역마다 부르면 원 API가 부역명까지 붙인 이름만 받아(왜 121) ALL 1번으로 받아 둠(5-2절 R5).
// ALL은 범위 칸을 무시하고 전체 행을 줌(2026-12-15: 0/1000, 0/5000, 1001/2000 모두 total 3150, 행 3150).
func (r *relay) allArrivals() ([]arrivalRow, time.Time, string, error) {
	v, at, state, err := r.cached("arr:ALL", r.ttl("R5"), func() (any, error) {
		b, err := r.upstream("realtimeStationArrival", "station=ALL",
			r.cfg.liveBase+"/"+url.PathEscape(r.cfg.liveKey)+"/json/realtimeStationArrival/ALL/0/1000/%20", liveOK)
		if err != nil {
			return nil, err
		}
		var body struct{ RealtimeArrivalList []json.RawMessage }
		if json.Unmarshal(b, &body) != nil {
			return nil, errUpstream
		}
		rows := make([]arrivalRow, 0, len(body.RealtimeArrivalList))
		for _, raw := range body.RealtimeArrivalList {
			var it struct{ StatnNm, StatnId string }
			if json.Unmarshal(raw, &it) == nil {
				rows = append(rows, arrivalRow{plain: plainName(it.StatnNm), statnID: it.StatnId, raw: raw})
			}
		}
		return rows, nil
	})
	if err != nil {
		return nil, at, state, err
	}
	return v.([]arrivalRow), at, state, nil
}

func (r *relay) arrivalsHandler(q url.Values) result {
	station := strings.TrimSpace(q.Get("station"))
	if station == "" {
		return errResult(http.StatusBadRequest)
	}
	list, _, _, err := r.subwayStations()
	if err != nil {
		return failResult(err)
	}
	if !list.plain[station] {
		return errResult(http.StatusNotFound)
	}
	rows, at, state, err := r.allArrivals()
	if err != nil {
		return failResult(err)
	}
	// 이름만으로는 도착 정보의 역 이름이 역 목록과 다른 역(이수 "총신대입구(이수)", 자양 "뚝섬유원지",
	// 응암 "응암순환(상선)")이 0행이라 statnId로도 맞춤(2026-12-16 ALL 응답, tickets/S5-T2.md 단위 2).
	ids := list.ids[station]
	items := []json.RawMessage{}
	for _, row := range rows {
		if row.plain == station || ids[row.statnID] {
			items = append(items, row.raw)
		}
	}
	code, msg := "INFO-000", "정상 처리되었습니다."
	if len(items) == 0 {
		code, msg = "INFO-200", "해당하는 데이터가 없습니다."
	}
	b, _ := json.Marshal(map[string]any{
		"errorMessage":        map[string]any{"status": 200, "code": code, "message": msg, "total": len(items)},
		"realtimeArrivalList": items,
	})
	return result{status: http.StatusOK, body: b, at: at, ttl: r.ttl("R5"), state: state}
}

// ---- 응답

type result struct {
	status int
	body   []byte
	at     time.Time
	ttl    time.Duration
	state  string
}

// 받아 둔 응답이 없을 때의 실패. 선에 닿았으면 503, 원 API가 실패했으면 502(5-2절 오류의 HTTP 상태).
func failResult(err error) result {
	if errors.Is(err, errLimit) {
		return errResult(http.StatusServiceUnavailable)
	}
	return errResult(http.StatusBadGateway)
}

func errResult(status int) result {
	b, _ := json.Marshal(map[string]string{"error": http.StatusText(status)})
	return result{status: status, body: b}
}

func (r *relay) passthrough(key, name string, load func() ([]byte, error)) result {
	v, at, state, err := r.cached(key, r.ttl(name), func() (any, error) { return load() })
	if err != nil {
		return failResult(err)
	}
	return result{status: http.StatusOK, body: v.([]byte), at: at, ttl: r.ttl(name), state: state}
}

func (r *relay) ServeHTTP(w http.ResponseWriter, req *http.Request) {
	start := r.now()
	var res result
	defer func() {
		r.logJSON(map[string]any{"kind": "request", "path": req.URL.Path, "query": req.URL.RawQuery,
			"status": res.status, "cache": res.state, "ms": r.now().Sub(start).Milliseconds()})
	}()
	handlers := map[string]func(url.Values) result{
		"/v1/bus/routes":       r.routesHandler,
		"/v1/bus/stations":     r.stationsHandler,
		"/v1/subway/stations":  r.subwayStationsHandler,
		"/v1/subway/positions": r.positionsHandler,
		"/v1/subway/arrivals":  r.arrivalsHandler,
		"/v1/bus/stops":        r.stopsHandler,
		"/v1/bus/stop-routes":  r.stopRoutesHandler,
		"/v1/bus/arrivals":     r.stopArrivalsHandler,
		"/v1/bus/positions":    r.busPositionsHandler,
	}
	switch h, ok := handlers[req.URL.Path]; {
	case req.URL.Path == "/healthz":
		res = result{status: http.StatusOK, body: []byte(`{"ok":true}`)}
	case !ok:
		res = errResult(http.StatusNotFound)
	case req.Method != http.MethodGet:
		res = errResult(http.StatusMethodNotAllowed)
	default:
		res = h(req.URL.Query())
	}
	age := 0
	if !res.at.IsZero() {
		age = int(r.now().Sub(res.at).Seconds())
		left := int(res.ttl.Seconds()) - age
		if left < 0 {
			left = 0
		}
		w.Header().Set("Cache-Control", fmt.Sprintf("public, max-age=%d", left))
		w.Header().Set("X-Cache", res.state)
	}
	w.Header().Set("Age", strconv.Itoa(age))
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(res.status)
	w.Write(res.body)
}

// 묵은 응답도 원 API가 실패할 때 주려고 남겨 둠. 하루가 넘게 묵은 것만 지움.
func (r *relay) sweep() {
	r.mu.Lock()
	defer r.mu.Unlock()
	now := r.now()
	for k, e := range r.cache {
		if now.Sub(e.at) > 48*time.Hour {
			delete(r.cache, k)
		}
	}
}

func newRelay(cfg *config, logger *log.Logger) *relay {
	var secret []string
	for _, k := range []string{cfg.busKey, cfg.listKey, cfg.liveKey} {
		if k == "" {
			continue
		}
		secret = append(secret, k)
		if dec, err := url.QueryUnescape(k); err == nil && dec != k {
			secret = append(secret, dec)
		}
	}
	return &relay{
		cfg: cfg, client: &http.Client{Timeout: 10 * time.Second},
		secret: secret, logger: logger, now: time.Now,
		cache: map[string]entry{}, inflight: map[string]*call{},
	}
}

func env(name, fallback string) string {
	if v := os.Getenv(name); v != "" {
		return v
	}
	return fallback
}

func loadConfig() (*config, error) {
	// https는 원 API가 응답하지 않아 http를 씀(docs/requirements.md 5-1절).
	cfg := &config{
		busBase:  env("BUS_API_BASE", "http://ws.bus.go.kr/api/rest/busRouteInfo"),
		stopBase: env("BUS_STOP_API_BASE", "http://ws.bus.go.kr/api/rest/stationinfo"),
		posBase:  env("BUS_POS_API_BASE", "http://ws.bus.go.kr/api/rest/buspos"),
		listBase: env("SUBWAY_LIST_API_BASE", "http://openapi.seoul.go.kr:8088"),
		liveBase: env("SUBWAY_LIVE_API_BASE", "http://swopenAPI.seoul.go.kr/api/subway"),
		busKey:   os.Getenv("DATA_GO_KR_KEY_ENCODED"),
		listKey:  os.Getenv("SEOUL_OPENAPI_KEY"),
		liveKey:  os.Getenv("SEOUL_SUBWAY_KEY"),
	}
	var empty []string
	for _, n := range []struct{ name, v string }{
		{"DATA_GO_KR_KEY_ENCODED", cfg.busKey}, {"SEOUL_OPENAPI_KEY", cfg.listKey}, {"SEOUL_SUBWAY_KEY", cfg.liveKey},
	} {
		if n.v == "" {
			empty = append(empty, n.name)
		}
	}
	if len(empty) > 0 {
		return nil, fmt.Errorf("인증키 환경 변수가 비어 있음: %s. .env를 읽어 두거나 Secret을 연결", strings.Join(empty, ", "))
	}
	return cfg, nil
}

func main() {
	logger := log.New(os.Stdout, "", 0)
	cfg, err := loadConfig()
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(2)
	}
	r := newRelay(cfg, logger)
	go func() {
		for range time.Tick(time.Hour) {
			r.sweep()
		}
	}()
	addr := env("ADDR", ":8080")
	r.logJSON(map[string]any{"kind": "start", "addr": addr})
	srv := &http.Server{Addr: addr, Handler: r, ReadHeaderTimeout: 5 * time.Second}
	if err := srv.ListenAndServe(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
