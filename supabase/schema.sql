Set-Location D:\flutter_stor

$dirs = @(
  "lib\config",
  "lib\models",
  "lib\services",
  "lib\providers",
  "lib\screens\customer",
  "lib\screens\admin",
  "lib\widgets",
  "lib\utils",
  "supabase"
)
$dirs | ForEach-Object { New-Item -ItemType Directory -Force -Path $_ | Out-Null }

$files = @(
  "pubspec.yaml",
  ".env.example",
  "README.md",
  "supabase\schema.sql",
  "lib\main.dart",
  "lib\config\env.dart",
  "lib\config\theme.dart",
  "lib\models\category_model.dart",
  "lib\models\product_model.dart",
  "lib\models\cart_item_model.dart",
  "lib\models\order_model.dart",
  "lib\services\supabase_service.dart",
  "lib\services\whatsapp_service.dart"
)
$files | ForEach-Object { New-Item -ItemType File -Force -Path $_ | Out-Null }