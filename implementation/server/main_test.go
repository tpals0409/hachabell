package main

import (
	"bytes"
	"encoding/json"
	"log"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"
)

const fakeKey = "FAKE%2BKEY%3D%3D"

type fake struct {
	calls atomic.Int32
	fail  atomic.Bool
}

func (f *fake) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	f.calls.Add(1)
	time.Sleep(30 * time.Millisecond)
	if f.fail.Load() {
		w.Write([]byte(`{"msgHeader":{"headerCd":"22"},"errorMessage":{"code":"ERROR-337"}}`))
		return
	}
	p := r.URL.Path
	switch {
	case strings.HasSuffix(p, "/getBusRouteList"):
		d := r.URL.Query().Get("strSrch")
		items := []map[string]string{}
		for _, rt := range []struct{ id, nm string }{{"100100073", "470"}, {"113000008", "급행470"}, {"100100001", "7016"}} {
			if strings.Contains(rt.nm, d) {
				items = append(items, map[string]string{"busRouteId": rt.id, "busRouteNm": rt.nm, "stStationNm": "a", "edStationNm": "b", "routeType": "3"})
			}
		}
		json.NewEncoder(w).Encode(map[string]any{"msgHeader": map[string]string{"headerCd": "0"}, "msgBody": map[string]any{"itemList": items}})
	case strings.HasSuffix(p, "/getStaionByRoute"):
		w.Write([]byte(`{"msgHeader":{"headerCd":"0"},"msgBody":{"itemList":[{"seq":"1","stationNm":"x"}]}}`))
	case strings.HasSuffix(p, "/getBusPosByRtid"):
		w.Write([]byte(`{"msgHeader":{"headerCd":"0"},"msgBody":{"itemList":[{"vehId":"113062016","plainNo":"서울74사7608","sectOrd":"11","lastStnId":"111000007","stopFlag":"0"},{"vehId":"113062120","plainNo":"서울75사1364","sectOrd":"5","lastStnId":"113000204","stopFlag":"1"}]}}`))
	case strings.HasSuffix(p, "/getStationByName"):
		if r.URL.Query().Get("stSrch") == "시청" {
			w.Write([]byte(`{"msgHeader":{"headerCd":"0"},"msgBody":{"itemList":[{"stNm":"시청역","arsId":"02001"},{"stNm":"시청","arsId":"0"},{"stNm":"시청역.덕수궁","arsId":"02002"},{"stNm":"서울시청","arsId":"02003"}]}}`))
		} else {
			w.Write([]byte(`{"msgHeader":{"headerCd":"4"},"msgBody":{"itemList":null}}`))
		}
	case strings.HasSuffix(p, "/getStationByUid"):
		w.Write([]byte(`{"msgHeader":{"headerCd":"0"},"msgBody":{"itemList":[{"busRouteId":"100100499","rtNm":"7212","staOrd":"137","adirection":"은평차고지","arrmsg1":"회차대기","traTime1":"11820"},{"busRouteId":"100100499","rtNm":"7212","staOrd":"5","adirection":"극동","arrmsg1":"3분후[1번째 전]","traTime1":"180"}]}}`))
	case strings.Contains(p, "/SearchSTNBySubwayLineInfo/"):
		if strings.HasSuffix(p, "06호선") {
			w.Write([]byte(`{"SearchSTNBySubwayLineInfo":{"RESULT":{"CODE":"INFO-000"},"row":[{"STATION_NM":"대흥(서강대앞)","LINE_NUM":"06호선","FR_CODE":"624","STATION_CD":"2624"},{"STATION_NM":"공덕","LINE_NUM":"06호선","FR_CODE":"626","STATION_CD":"2626"},{"STATION_NM":"응암","LINE_NUM":"06호선","FR_CODE":"610","STATION_CD":"2611"}]}}`))
		} else {
			w.Write([]byte(`{"RESULT":{"CODE":"INFO-200"}}`))
		}
	case strings.Contains(p, "/realtimeStationArrival/ALL/"):
		w.Write([]byte(`{"errorMessage":{"code":"INFO-000"},"realtimeArrivalList":[{"statnNm":"대흥(서강대앞)","btrainNo":"1"},{"statnNm":"공덕","btrainNo":"2"},{"statnNm":"대흥(서강대앞)","btrainNo":"3"},{"statnNm":"응암순환(상선)","statnId":"1006000610","btrainNo":"4"}]}`))
	default:
		w.Write([]byte(`{"errorMessage":{"code":"INFO-000","message":"key LIVEKEY456 FAKE+KEY=="},"realtimePositionList":[],"realtimeArrivalList":[]}`))
	}
}

func setup(t *testing.T) (*relay, *fake, *bytes.Buffer) {
	t.Helper()
	f := &fake{}
	up := httptest.NewServer(f)
	t.Cleanup(up.Close)
	var logs bytes.Buffer
	cfg := &config{busBase: up.URL, stopBase: up.URL, posBase: up.URL, listBase: up.URL, liveBase: up.URL, busKey: fakeKey, listKey: "LISTKEY123", liveKey: "LIVEKEY456"}
	return newRelay(cfg, log.New(&logs, "", 0)), f, &logs
}

func do(r *relay, target string) *httptest.ResponseRecorder {
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, target, nil))
	return rec
}

func q(s string) string { return url.QueryEscape(s) }

func TestRoutesFromDailyList(t *testing.T) {
	r, f, _ := setup(t)
	var body struct {
		MsgHeader struct{ HeaderCd string }
		MsgBody   struct{ ItemList []struct{ BusRouteNm string } }
	}
	json.Unmarshal(do(r, "/v1/bus/routes?number=470").Body.Bytes(), &body)
	if len(body.MsgBody.ItemList) != 2 || body.MsgBody.ItemList[0].BusRouteNm != "470" {
		t.Fatalf("470 결과 = %+v, want 470, 급행470", body.MsgBody.ItemList)
	}
	do(r, "/v1/bus/routes?number=4")
	do(r, "/v1/bus/routes?number=47")
	if n := f.calls.Load(); n != 10 {
		t.Fatalf("원 호출 = %d, want 10(0~9 한 번씩)", n)
	}
	json.Unmarshal(do(r, "/v1/bus/routes?number=999").Body.Bytes(), &body)
	if body.MsgHeader.HeaderCd != "4" {
		t.Fatalf("결과 없음의 headerCd = %q, want 4", body.MsgHeader.HeaderCd)
	}
}

func TestSameRequestCallsUpstreamOnce(t *testing.T) {
	r, f, _ := setup(t)
	var wg sync.WaitGroup
	for i := 0; i < 10; i++ {
		wg.Add(1)
		go func() { defer wg.Done(); do(r, "/v1/subway/positions?line="+q("6호선")) }()
	}
	wg.Wait()
	rec := do(r, "/v1/subway/positions?line="+q("6호선"))
	if rec.Header().Get("X-Cache") != "HIT" || rec.Header().Get("Age") == "" {
		t.Fatalf("X-Cache=%q Age=%q", rec.Header().Get("X-Cache"), rec.Header().Get("Age"))
	}
	if n := f.calls.Load(); n != 1 {
		t.Fatalf("원 호출 = %d, want 1", n)
	}
}

func TestStaleOnFailure(t *testing.T) {
	r, f, _ := setup(t)
	t.Setenv("TTL_R4", "0")
	do(r, "/v1/subway/positions?line="+q("6호선"))
	f.fail.Store(true)
	rec := do(r, "/v1/subway/positions?line="+q("6호선"))
	if rec.Code != 200 || rec.Header().Get("X-Cache") != "STALE" {
		t.Fatalf("실패 때 묵은 응답: code=%d X-Cache=%q", rec.Code, rec.Header().Get("X-Cache"))
	}
	if rec := do(r, "/v1/subway/positions?line="+q("5호선")); rec.Code != 502 || rec.Body.String() != `{"error":"Bad Gateway"}` {
		t.Fatalf("받아 둔 것 없는 실패: %d %s", rec.Code, rec.Body.String())
	}
}

func TestNotFoundAndBadRequestSkipUpstream(t *testing.T) {
	r, f, _ := setup(t)
	do(r, "/v1/bus/routes?number=470")
	do(r, "/v1/subway/stations?line=06%ED%98%B8%EC%84%A0")
	base := f.calls.Load()
	cases := map[string]int{
		"/v1/bus/routes":                               400,
		"/v1/subway/stations?name=%20":                 400,
		"/v1/nope":                                     404,
		"/v1/bus/stations?routeId=999":                 404,
		"/v1/subway/positions?line=" + q("10호선"):       404,
		"/v1/subway/positions?line=" + q("06호선"):       404,
		"/v1/subway/arrivals?station=" + q("대흥(서강대앞)"): 404,
		"/v1/subway/arrivals?station=" + q("없는역"):      404,
	}
	for target, want := range cases {
		if c := do(r, target).Code; c != want {
			t.Errorf("%s = %d, want %d", target, c, want)
		}
	}
	if n := f.calls.Load() - base; n != 0 {
		t.Fatalf("원 호출 = %d, want 0", n)
	}
	if c := do(r, "/v1/subway/arrivals?station="+q("대흥")).Code; c != 200 {
		t.Fatalf("부역명을 뺀 이름 대흥 = %d, want 200", c)
	}
}

func TestSubwayStationFilter(t *testing.T) {
	r, f, _ := setup(t)
	var body struct {
		List   struct{ Row []struct{ STATION_NM string } } `json:"SearchSTNBySubwayLineInfo"`
		RESULT struct{ CODE string }
	}
	json.Unmarshal(do(r, "/v1/subway/stations?name="+q("공")+"&line=%20").Body.Bytes(), &body)
	if len(body.List.Row) != 1 || body.List.Row[0].STATION_NM != "공덕" {
		t.Fatalf("공 = %+v", body.List.Row)
	}
	json.Unmarshal(do(r, "/v1/subway/stations?name="+q("없음")).Body.Bytes(), &body)
	if body.RESULT.CODE != "INFO-200" {
		t.Fatalf("결과 없음 = %q", body.RESULT.CODE)
	}
	if n := f.calls.Load(); n != 9 {
		t.Fatalf("원 호출 = %d, want 9", n)
	}
}

func TestKeyNeverLeaks(t *testing.T) {
	r, _, logs := setup(t)
	do(r, "/v1/bus/routes?number=470")
	rec := do(r, "/v1/subway/positions?line="+q("6호선"))
	out := rec.Body.String() + logs.String()
	for _, k := range []string{fakeKey, "FAKE+KEY==", "LISTKEY123", "LIVEKEY456"} {
		if strings.Contains(out, k) {
			t.Fatalf("key %q leaked", k)
		}
	}
}

func TestUnreachableUpstreamHidesKey(t *testing.T) {
	var logs bytes.Buffer
	cfg := &config{busBase: "http://127.0.0.1:1", busKey: fakeKey, listKey: "a", liveKey: "b"}
	r := newRelay(cfg, log.New(&logs, "", 0))
	if rec := do(r, "/v1/bus/routes?number=470"); rec.Code != http.StatusBadGateway {
		t.Fatalf("status = %d, want 502", rec.Code)
	}
	if strings.Contains(logs.String(), fakeKey) || strings.Contains(logs.String(), "serviceKey") {
		t.Fatalf("key leaked in log")
	}
	if !strings.Contains(logs.String(), `"op":"getBusRouteList"`) {
		t.Fatalf("원 호출 로그 없음")
	}
}

func TestDailyLine(t *testing.T) {
	r, f, _ := setup(t)
	t.Setenv("LINE_SUBWAY_LIVE", "3")
	clock := time.Date(2026, 12, 15, 23, 59, 0, 0, kst)
	r.now = func() time.Time { return clock }
	for _, l := range []string{"1호선", "2호선", "3호선"} {
		if c := do(r, "/v1/subway/positions?line="+q(l)).Code; c != 200 {
			t.Fatalf("%s = %d", l, c)
		}
	}
	if rec := do(r, "/v1/subway/positions?line="+q("4호선")); rec.Code != 503 || rec.Body.String() != `{"error":"Service Unavailable"}` {
		t.Fatalf("4번째 = %d %s, want 503", rec.Code, rec.Body.String())
	}
	if c := do(r, "/v1/subway/arrivals?station="+q("공덕")).Code; c != 503 {
		t.Fatalf("R4와 R5는 함께 셈: arrivals = %d, want 503", c)
	}
	if n := f.calls.Load(); n != 3+9 {
		t.Fatalf("원 호출 = %d, want 12(R4 3번, 역 목록 9번)", n)
	}
	clock = clock.Add(40 * time.Second)
	rec := do(r, "/v1/subway/positions?line="+q("1호선"))
	age, _ := strconv.Atoi(rec.Header().Get("Age"))
	if rec.Code != 200 || age <= 30 {
		t.Fatalf("받아 둔 호선 = %d Age=%d, want 200과 30보다 큰 Age", rec.Code, age)
	}
	clock = clock.Add(30 * time.Second)
	if c := do(r, "/v1/subway/positions?line="+q("4호선")).Code; c != 200 {
		t.Fatalf("한국 시각 0시 뒤 = %d, want 200", c)
	}
}

func TestArrivalsFromAll(t *testing.T) {
	r, f, _ := setup(t)
	var body struct {
		RealtimeArrivalList []struct{ BtrainNo string }
	}
	json.Unmarshal(do(r, "/v1/subway/arrivals?station="+q("대흥")).Body.Bytes(), &body)
	if len(body.RealtimeArrivalList) != 2 || body.RealtimeArrivalList[0].BtrainNo != "1" || body.RealtimeArrivalList[1].BtrainNo != "3" {
		t.Fatalf("대흥 = %+v, want 열차 1, 3", body.RealtimeArrivalList)
	}
	do(r, "/v1/subway/arrivals?station="+q("공덕"))
	if n := f.calls.Load(); n != 9+1 {
		t.Fatalf("원 호출 = %d, want 10(역 목록 9, ALL 1)", n)
	}
}

func TestArrivalsByStationID(t *testing.T) {
	r, _, _ := setup(t)
	var body struct {
		RealtimeArrivalList []struct{ BtrainNo string }
	}
	json.Unmarshal(do(r, "/v1/subway/arrivals?station="+q("응암")).Body.Bytes(), &body)
	if len(body.RealtimeArrivalList) != 1 || body.RealtimeArrivalList[0].BtrainNo != "4" {
		t.Fatalf("응암 = %+v, want 열차 4(statnId 1006000610의 응암순환(상선))", body.RealtimeArrivalList)
	}
}

func TestStatnID(t *testing.T) {
	for code, want := range map[string]string{"736": "1007000736", "234-3": "1002002343", "P549": "1005080549", "P157-1": "1001801571"} {
		line := "0" + want[3:4] + "호선"
		if got := statnID(line, code); got != want {
			t.Errorf("statnID(%s, %s) = %s, want %s", line, code, got, want)
		}
	}
}

func TestStopsByName(t *testing.T) {
	r, f, _ := setup(t)
	var body struct {
		MsgHeader struct{ HeaderCd string }
		MsgBody   struct{ ItemList []struct{ StNm, ArsId string } }
	}
	raw := do(r, "/v1/bus/stops?name="+q("시청")).Body.Bytes()
	json.Unmarshal(raw, &body)
	if len(body.MsgBody.ItemList) != 3 {
		t.Fatalf("시청 = %s, want arsId 0을 뺀 3행", raw)
	}
	before := f.calls.Load()
	body.MsgBody.ItemList = nil
	json.Unmarshal(do(r, "/v1/bus/stops?name="+q("시청역")).Body.Bytes(), &body)
	if len(body.MsgBody.ItemList) != 2 || body.MsgBody.ItemList[0].ArsId != "02001" || f.calls.Load() != before {
		t.Fatalf("시청역 = %+v 원 호출 %d, want 받아 둔 시청 결과에서 2행, 원 호출 0", body.MsgBody.ItemList, f.calls.Load()-before)
	}
	json.Unmarshal(do(r, "/v1/bus/stops?name="+q("없는곳")).Body.Bytes(), &body)
	if body.MsgHeader.HeaderCd != "4" {
		t.Fatalf("없는곳 headerCd = %s, want 4", body.MsgHeader.HeaderCd)
	}
	if c := do(r, "/v1/bus/stops?name="+q("역 ")).Code; c != 400 {
		t.Fatalf("1글자 = %d, want 400", c)
	}
}

func TestStopRoutesShareArrivals(t *testing.T) {
	r, f, _ := setup(t)
	if c := do(r, "/v1/bus/arrivals?arsId=12007").Code; c != 200 {
		t.Fatalf("R8 = %d", c)
	}
	before := f.calls.Load()
	var body struct {
		MsgBody struct{ ItemList []map[string]string }
	}
	json.Unmarshal(do(r, "/v1/bus/stop-routes?arsId=12007").Body.Bytes(), &body)
	if f.calls.Load() != before || len(body.MsgBody.ItemList) != 2 || body.MsgBody.ItemList[1]["staOrd"] != "5" {
		t.Fatalf("R7 = %+v 원 호출 %d, want R8 응답에서 2행, 원 호출 0", body.MsgBody.ItemList, f.calls.Load()-before)
	}
	if _, ok := body.MsgBody.ItemList[0]["arrmsg1"]; ok {
		t.Fatalf("R7에 도착 칸 arrmsg1이 남음")
	}
	for _, bad := range []string{"1234", "123456", "abcde", ""} {
		if c := do(r, "/v1/bus/stop-routes?arsId="+bad).Code; c != 400 {
			t.Fatalf("arsId %q = %d, want 400", bad, c)
		}
	}
}

func TestBusPositions(t *testing.T) {
	r, f, _ := setup(t)
	do(r, "/v1/bus/routes?number=470")
	before := f.calls.Load()
	var body struct {
		MsgBody struct{ ItemList []map[string]string }
	}
	json.Unmarshal(do(r, "/v1/bus/positions?routeId=100100073").Body.Bytes(), &body)
	if len(body.MsgBody.ItemList) != 2 || body.MsgBody.ItemList[0]["vehId"] != "113062016" || body.MsgBody.ItemList[0]["sectOrd"] != "11" {
		t.Fatalf("R9 470 = %+v, want 원 응답 2행", body.MsgBody.ItemList)
	}
	if rec := do(r, "/v1/bus/positions?routeId=100100073"); rec.Header().Get("X-Cache") != "HIT" {
		t.Fatalf("30초 안 2번째 X-Cache = %q, want HIT", rec.Header().Get("X-Cache"))
	}
	for target, want := range map[string]int{"/v1/bus/positions?routeId=999": 404, "/v1/bus/positions": 400, "/v1/bus/positions?routeId=%20": 400} {
		if c := do(r, target).Code; c != want {
			t.Errorf("%s = %d, want %d", target, c, want)
		}
	}
	if n := f.calls.Load() - before; n != 1 {
		t.Fatalf("원 호출 = %d, want 1(첫 R9만)", n)
	}
}
