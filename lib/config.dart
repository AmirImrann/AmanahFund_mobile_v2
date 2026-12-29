/// Address of the Laravel server, used by every page.
///
/// When your computer's IP changes, edit it here once or run:
/// flutter run --dart-define=API_URL=http://YOUR-IP:8000
const String apiBaseUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://amanahfund.indonesiacentral.cloudapp.azure.com',
);
