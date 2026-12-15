// 하차 알림의 때. 웹 첫 조각 implementation/alarm.js와 같은 규칙.
// 2정류장 전과 1정류장 전. 가정. 작업 기록 결정 A4(카카오버스 "2번째 전", "1번째 전")
func alertFor(remaining: Int) -> String? {
    switch remaining {
    case 2: "2정류장 뒤 내려요"
    case 1: "다음 정류장에서 내려요"
    default: nil
    }
}
