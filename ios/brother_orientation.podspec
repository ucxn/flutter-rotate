Pod::Spec.new do |s|
  s.name             = 'brother_orientation'
  s.version          = '0.1.0'
  s.summary          = 'Cross-platform orthogonal orientation engine for Flutter.'
  s.description      = 'Cross-platform orthogonal orientation engine, physical orientation monitor, system bar controls, and settings UI for Flutter.'
  s.homepage         = 'https://github.com/ucxn/flutter-rotate'
  s.license          = { :file => '../LICENSE.md' }
  s.author           = { 'BroTech' => 'https://github.com/ucxn' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.frameworks       = 'UIKit', 'CoreMotion'
  s.platform         = :ios, '13.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version    = '5.0'
end