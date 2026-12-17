/// An error that a layer below the UI reports to its caller.
class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  String toString() => message;
}
