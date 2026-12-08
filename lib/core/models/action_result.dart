class ActionResult {
  const ActionResult._({
    required this.isSuccess,
    this.message,
  });

  factory ActionResult.success([String? message]) {
    return ActionResult._(isSuccess: true, message: message);
  }

  factory ActionResult.failure(String message) {
    return ActionResult._(isSuccess: false, message: message);
  }

  final bool isSuccess;
  final String? message;
}