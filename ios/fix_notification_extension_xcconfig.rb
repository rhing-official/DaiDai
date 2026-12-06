require 'xcodeproj'

project_path = 'Runner.xcodeproj'
project = Xcodeproj::Project.open(project_path)

runner_target = project.targets.find { |t| t.name == 'Runner' }
ext_target = project.targets.find { |t| t.name == 'NotificationService' }
raise 'targets not found' unless runner_target && ext_target

# RunnerのDebug/Release.xcconfigはPods-Runner（Firebase等、多数のpod）のxcconfigを
# #include? しており、拡張機能には不要な設定まで持ち込んでしまう。拡張機能はpodを
# 使わないため、FLUTTER_BUILD_NAME/NUMBER等だけを持つGenerated.xcconfigを直接使う。
generated_xcconfig = project.files.find { |f| f.path == 'Flutter/Generated.xcconfig' }
raise 'Generated.xcconfig reference not found' unless generated_xcconfig

ext_target.build_configurations.each do |config|
  config.base_configuration_reference = generated_xcconfig
end

project.save
puts 'Set base xcconfig references for NotificationService target.'
