// 생성된 파일. implementation/ios/tools/make_route470_swift.py로 다시 만듦.
// 서울 간선 470(busRouteId 100100073) 안골마을 방면 정류장 차례와 좌표.
// 출처: 서울특별시_노선정보조회 getStaionByRoute, 2026-12-15 받음. 한 방향만 다룸(작업 기록 결정 A3).
import CoreLocation

struct Stop {
    let name: String
    let arsId: String
    let coordinate: CLLocationCoordinate2D
}

enum Route470 {
    static let number = "470"
    static let stops: [Stop] = [
        Stop(name: "서부면허시험장", arsId: "14110", coordinate: .init(latitude: 37.5774012358, longitude: 126.8802386693)),
        Stop(name: "월드컵파크3단지정문", arsId: "14116", coordinate: .init(latitude: 37.573822, longitude: 126.889228)),
        Stop(name: "월드컵파크2단지.에스플렉스센터", arsId: "14117", coordinate: .init(latitude: 37.575267, longitude: 126.890647)),
        Stop(name: "상암DMC홍보관.YTN", arsId: "14286", coordinate: .init(latitude: 37.577985, longitude: 126.891323)),
        Stop(name: "누리꿈스퀘어.MBC", arsId: "14307", coordinate: .init(latitude: 37.578988, longitude: 126.889637)),
        Stop(name: "월드컵파크5단지.상암중고등학교입구", arsId: "14288", coordinate: .init(latitude: 37.580921, longitude: 126.886335)),
        Stop(name: "구룡근린공원", arsId: "14290", coordinate: .init(latitude: 37.5834310105, longitude: 126.8826124496)),
        Stop(name: "DMC첨단산업센터", arsId: "14111", coordinate: .init(latitude: 37.585347, longitude: 126.885192)),
        Stop(name: "수색교", arsId: "12003", coordinate: .init(latitude: 37.585759, longitude: 126.888672)),
        Stop(name: "수색역앞", arsId: "12005", coordinate: .init(latitude: 37.5832230348, longitude: 126.8932380184)),
        Stop(name: "디지털미디어시티역", arsId: "12007", coordinate: .init(latitude: 37.579047, longitude: 126.900505)),
        Stop(name: "북가좌동삼거리", arsId: "13001", coordinate: .init(latitude: 37.5754463835, longitude: 126.9045265135)),
        Stop(name: "DMC래미안e편한세상.요진아파트", arsId: "13003", coordinate: .init(latitude: 37.5716775164, longitude: 126.9096099146)),
        Stop(name: "모래내시장.가좌역", arsId: "13005", coordinate: .init(latitude: 37.5690774104, longitude: 126.9150627853)),
        Stop(name: "사천교", arsId: "13007", coordinate: .init(latitude: 37.567558, longitude: 126.918153)),
        Stop(name: "연희104고지앞.궁동근린공원", arsId: "13008", coordinate: .init(latitude: 37.56628429, longitude: 126.9250825384)),
        Stop(name: "서대문우체국", arsId: "13010", coordinate: .init(latitude: 37.561955, longitude: 126.931992)),
        Stop(name: "연세대앞", arsId: "13012", coordinate: .init(latitude: 37.559959, longitude: 126.935341)),
        Stop(name: "세브란스병원앞", arsId: "13014", coordinate: .init(latitude: 37.5599674551, longitude: 126.9384506818)),
        Stop(name: "이대후문", arsId: "13016", coordinate: .init(latitude: 37.5626001751, longitude: 126.9433012302)),
        Stop(name: "영천시장", arsId: "13133", coordinate: .init(latitude: 37.57022, longitude: 126.962027)),
        Stop(name: "금화초등학교.서울시교육청", arsId: "13134", coordinate: .init(latitude: 37.5679014179, longitude: 126.9643259996)),
        Stop(name: "서대문역사거리.농협중앙회", arsId: "02281", coordinate: .init(latitude: 37.5669222408, longitude: 126.9678855112)),
        Stop(name: "서울역사박물관.경희궁앞", arsId: "01007", coordinate: .init(latitude: 37.569135, longitude: 126.97038)),
        Stop(name: "광화문역", arsId: "01009", coordinate: .init(latitude: 37.5701416811, longitude: 126.9763534416)),
        Stop(name: "종로1가.종각역", arsId: "01011", coordinate: .init(latitude: 37.5701482455, longitude: 126.9810660928)),
        Stop(name: "종로2가", arsId: "01013", coordinate: .init(latitude: 37.57017, longitude: 126.984991)),
        Stop(name: "종로2가.삼일교", arsId: "01004", coordinate: .init(latitude: 37.5685792736, longitude: 126.9876130976)),
        Stop(name: "명동성당.남대문세무서", arsId: "02001", coordinate: .init(latitude: 37.5649848069, longitude: 126.9875299251)),
        Stop(name: "남산1호터널", arsId: "02289", coordinate: .init(latitude: 37.5574051765, longitude: 126.9921666231)),
        Stop(name: "순천향대학병원.한남오거리", arsId: "03165", coordinate: .init(latitude: 37.5354906847, longitude: 127.0057290409)),
        Stop(name: "신사역.푸른저축은행", arsId: "22015", coordinate: .init(latitude: 37.5141369914, longitude: 127.0200636589)),
        Stop(name: "논현역", arsId: "22013", coordinate: .init(latitude: 37.5072264964, longitude: 127.0230319441)),
        Stop(name: "지하철2호선강남역", arsId: "22011", coordinate: .init(latitude: 37.501795842, longitude: 127.0257426414)),
        Stop(name: "신분당선강남역", arsId: "22009", coordinate: .init(latitude: 37.495848, longitude: 127.028538)),
        Stop(name: "래미안아파트.파이낸셜뉴스", arsId: "22007", coordinate: .init(latitude: 37.491895, longitude: 127.030405)),
        Stop(name: "뱅뱅사거리", arsId: "22005", coordinate: .init(latitude: 37.487667, longitude: 127.032432)),
        Stop(name: "양재역.서초문화예술회관", arsId: "22003", coordinate: .init(latitude: 37.48261, longitude: 127.035902)),
        Stop(name: "말죽거리공원사거리", arsId: "22001", coordinate: .init(latitude: 37.47859, longitude: 127.038482)),
        Stop(name: "매헌시민의숲사거리", arsId: "22044", coordinate: .init(latitude: 37.472854, longitude: 127.038548)),
        Stop(name: "매헌시민의숲", arsId: "22046", coordinate: .init(latitude: 37.470364, longitude: 127.03875)),
        Stop(name: "염곡마을.서초50플러스센터", arsId: "22036", coordinate: .init(latitude: 37.46156, longitude: 127.049473)),
        Stop(name: "탑성마을.서초포레스타입구", arsId: "22038", coordinate: .init(latitude: 37.457572, longitude: 127.058726)),
        Stop(name: "서초포레스타2단지앞", arsId: "22116", coordinate: .init(latitude: 37.455488, longitude: 127.063037)),
        Stop(name: "안골마을", arsId: "22330", coordinate: .init(latitude: 37.4562835966, longitude: 127.0623888747)),
    ]
}
