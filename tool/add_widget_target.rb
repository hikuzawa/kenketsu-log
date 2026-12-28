#!/usr/bin/env ruby
# Idempotently attaches the KenketsuWidgetExtension WidgetKit target and App Group
# entitlements to ios/Runner.xcodeproj on macOS runners prior to xcodebuild.
require 'xcodeproj'

project_path = File.expand_path('../ios/Runner.xcodeproj', __dir__)
project = Xcodeproj::Project.open(project_path)

runner_target = project.targets.find { |t| t.name == 'Runner' }
raise 'Runner target not found' unless runner_target

# Ensure Runner has Runner.entitlements (App Group: group.com.hikuzawa.kenketsulog)
runner_target.build_configurations.each do |cfg|
  cfg.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

widget_name = 'KenketsuWidgetExtension'
widget_target = project.targets.find { |t| t.name == widget_name }
unless widget_target
  widget_target = project.new_target(:app_extension, widget_name, :ios, '17.0')
  group = project.main_group.find_subpath('KenketsuWidget', true)
  group.set_source_tree('<group>')
  group.set_path('KenketsuWidget')

  swift_ref = group.new_reference('KenketsuWidget.swift')
  group.new_reference('Info.plist')
  group.new_reference('KenketsuWidget.entitlements')

  widget_target.source_build_phase.add_file_reference(swift_ref)

  widget_target.build_configurations.each do |cfg|
    cfg.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.hikuzawa.kenketsulog.KenketsuWidget'
    cfg.build_settings['INFOPLIST_FILE'] = 'KenketsuWidget/Info.plist'
    cfg.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'KenketsuWidget/KenketsuWidget.entitlements'
    cfg.build_settings['SWIFT_VERSION'] = '5.0'
    cfg.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
    cfg.build_settings['TARGETED_DEVICE_FAMILY'] = '1,2'
    cfg.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
    cfg.build_settings['SKIP_INSTALL'] = 'YES'
    cfg.build_settings['LD_RUNPATH_SEARCH_PATHS'] = '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
    cfg.build_settings['CURRENT_PROJECT_VERSION'] = '$(FLUTTER_BUILD_NUMBER)'
    cfg.build_settings['MARKETING_VERSION'] = '$(FLUTTER_BUILD_NAME)'
    cfg.build_settings['DEVELOPMENT_TEAM'] = '6GL9NKHVDK'
    if cfg.name == 'Release' || cfg.name == 'Profile'
      cfg.build_settings['CODE_SIGN_STYLE'] = 'Manual'
      cfg.build_settings['CODE_SIGN_IDENTITY'] = 'Apple Distribution'
      cfg.build_settings['PROVISIONING_PROFILE_SPECIFIER'] = ENV.fetch('WIDGET_PROFILE_NAME', 'KenketsuLog Widget App Store')
    end
  end

  runner_target.add_dependency(widget_target)
  embed_phase = runner_target.copy_files_build_phases.find { |p| p.name == 'Embed App Extensions' }
  embed_phase ||= runner_target.new_copy_files_build_phase('Embed App Extensions')
  embed_phase.dst_subfolder_spec = '13' # PlugIns
  build_file = embed_phase.add_file_reference(widget_target.product_reference)
  build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
end

project.save
puts "Configured #{widget_name} + Runner App Group entitlements successfully."
