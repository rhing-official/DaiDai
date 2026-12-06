require 'xcodeproj'

project_path = 'Runner.xcodeproj'
project = Xcodeproj::Project.open(project_path)

runner_target = project.targets.find { |t| t.name == 'Runner' }
raise 'Runner target not found' unless runner_target

if project.targets.any? { |t| t.name == 'NotificationService' }
  puts 'NotificationService target already exists, aborting.'
  exit 1
end

ext_target = project.new_target(
  :app_extension,
  'NotificationService',
  :ios,
  '15.0',
  nil,
  :swift
)

group = project.main_group.new_group('NotificationService', 'NotificationService')
swift_file_ref = group.new_reference('NotificationService.swift')
plist_file_ref = group.new_reference('Info.plist')

ext_target.source_build_phase.add_file_reference(swift_file_ref)

common_settings = {
  'PRODUCT_BUNDLE_IDENTIFIER' => 'jp.rhing.daidai.NotificationService',
  'PRODUCT_NAME' => '$(TARGET_NAME)',
  'CODE_SIGN_STYLE' => 'Automatic',
  'DEVELOPMENT_TEAM' => 'BJCD35S5D7',
  'INFOPLIST_FILE' => 'NotificationService/Info.plist',
  'SWIFT_VERSION' => '5.0',
  'TARGETED_DEVICE_FAMILY' => '1,2',
  'IPHONEOS_DEPLOYMENT_TARGET' => '15.0',
  'CURRENT_PROJECT_VERSION' => '$(FLUTTER_BUILD_NUMBER)',
  'MARKETING_VERSION' => '$(FLUTTER_BUILD_NAME)',
  'GENERATE_INFOPLIST_FILE' => 'NO',
  'LD_RUNPATH_SEARCH_PATHS' => ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks'],
  'SKIP_INSTALL' => 'YES',
}

ext_target.build_configurations.each do |config|
  common_settings.each { |k, v| config.build_settings[k] = v }
end

runner_target.add_dependency(ext_target)

embed_phase = runner_target.new_copy_files_build_phase('Embed Foundation Extensions')
embed_phase.dst_subfolder_spec = '13' # PlugIns
embed_phase.symbol_dst_subfolder_spec = :plug_ins
build_file = embed_phase.add_file_reference(ext_target.product_reference)
build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

project.save

puts 'Added NotificationService app extension target.'
