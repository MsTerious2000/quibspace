bool circleHitsRect(
  double cx,
  double cy,
  double r,
  double left,
  double top,
  double right,
  double bottom,
) {
  final nx = cx.clamp(left, right).toDouble();
  final ny = cy.clamp(top, bottom).toDouble();
  final dx = cx - nx;
  final dy = cy - ny;
  return dx * dx + dy * dy < r * r;
}
