Pod::Spec.new do |s|
  s.name             = 'bro_rotate'
  s.version          = '1.0.7'
  s.summary          = '哥哥科技旋转引擎（Flutter 插件），屏幕方向策略、实际朝向监测、系统栏控制与设置页。'
  s.description      = 'Cross-platform orthogonal orientation engine, physical orientation monitor, system bar controls, and settings UI for Flutter.'
  s.homepage         = 'https://github.com/ucxn/flutter-rotate'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'BroTech' => 'https://github.com/ucxn' }
  s.source           = { :path => '.' }
  s.source_files     = 'bro_rotate/Sources/bro_rotate/**/*.swift'
  s.dependency 'Flutter'
  s.frameworks       = 'UIKit', 'CoreMotion'
  s.platform         = :ios, '13.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version    = '5.0'
end