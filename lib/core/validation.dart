import 'models.dart';

String? validateBabyName(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? 'Enter a name for the baby.' : null;
}

String? validatePositiveNumber(String? value, String label) {
  final number = double.tryParse(value?.trim() ?? '');
  if (number == null || number <= 0) return '$label must be greater than zero.';
  return null;
}

String? validateFeed(FeedingMethod method, BreastSide? side, String? amount) {
  if (method == FeedingMethod.breast && side == null) {
    return 'Choose Left, Right, or Both.';
  }
  if (method == FeedingMethod.formula &&
      (double.tryParse(amount?.trim() ?? '') ?? 0) <= 0) {
    return 'Enter the amount consumed.';
  }
  return null;
}

double ouncesToMl(double ounces) => ounces * 29.5735295625;
double poundsToKg(double pounds) => pounds * 0.45359237;
double inchesToCm(double inches) => inches * 2.54;
