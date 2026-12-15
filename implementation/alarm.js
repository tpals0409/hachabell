// 하차 알림의 때. 브라우저는 전역 함수로, node 검사는 module.exports로 씀.
// 2정류장 전과 1정류장 전. 가정. 작업 기록 결정 A4(카카오버스 "2번째 전", "1번째 전")
function alertFor(remaining) {
  if (remaining === 2) return '2정류장 뒤 내려요';
  if (remaining === 1) return '다음 정류장에서 내려요';
  return null;
}

if (typeof module !== 'undefined') module.exports = { alertFor };
