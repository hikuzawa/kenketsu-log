#!/usr/bin/env ruby
# Idempotently attaches the KenketsuWidgetExtension WidgetKit target and App Group
# entitlements to ios/Runner.xcodeproj on macOS runners prior to xcodebuild.
require 'xcodeproj'

ios_dir = File.expand_path('../ios', __dir__)
project_path = File.join(ios_dir, 'Runner.xcodeproj')
project = Xcodeproj::Project.open(project_path)

# Read FLUTTER_BUILD_NAME / FLUTTER_BUILD_NUMBER written by `flutter build ios`
generated_xcconfig = File.join(ios_dir, 'Flutter', 'Generated.xcconfig')
build_name = '1.0.0'
build_number = ENV.fetch('BUILD_NUMBER', '1')
if File.exist?(generated_xcconfig)
  File.readlines(generated_xcconfig).each do |line|
    if line =~ /^FLUTTER_BUILD_NAME=(.+)$/
      build_name = Regexp.last_match(1).strip
    elsif line =~ /^FLUTTER_BUILD_NUMBER=(.+)$/
      build_number = Regexp.last_match(1).strip
    end
  end
end
puts "Using build version #{build_name} (#{build_number}) for KenketsuWidgetExtension"

runner_target = project.targets.find { |t| t.name == 'Runner' }
raise 'Runner target not found' unless runner_target

# Ensure Runner has Runner.entitlements (App Group: group.com.hikuzawa.kenketsulog)
runner_target.build_configurations.each do |cfg|
  cfg.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

# Ensure Runner includes Runner/PrivacyInfo.xcprivacy in its Resources build phase
runner_group = project.main_group.find_subpath('Runner', false)
if runner_group && File.exist?(File.join(ios_dir, 'Runner', 'PrivacyInfo.xcprivacy'))
  runner_priv = runner_group.files.find { |f| f.path == 'PrivacyInfo.xcprivacy' } ||
                runner_group.new_reference('PrivacyInfo.xcprivacy')
  unless runner_target.resources_build_phase.files_references.include?(runner_priv)
    runner_target.resources_build_phase.add_file_reference(runner_priv)
  end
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
  priv_ref = group.new_reference('PrivacyInfo.xcprivacy')

  widget_target.source_build_phase.add_file_reference(swift_ref)
  widget_target.resources_build_phase.add_file_reference(priv_ref)

  runner_target.add_dependency(widget_target)
  embed_phase = runner_target.copy_files_build_phases.find { |p| p.name == 'Embed App Extensions' }
  embed_phase ||= runner_target.new_copy_files_build_phase('Embed App Extensions')
  embed_phase.dst_subfolder_spec = '13' # PlugIns
  embed_phase.dst_path = ''
  build_file = embed_phase.add_file_reference(widget_target.product_reference)
  build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

  # Place Embed App Extensions before Thin Binary to avoid Xcode build cycles
  thin_idx = runner_target.build_phases.index { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
  if thin_idx
    runner_target.build_phases.delete(embed_phase)
    runner_target.build_phases.insert(thin_idx, embed_phase)
  end
end

widget_target.build_configurations.each do |cfg|
  cfg.build_settings['PRODUCT_NAME'] = '$(TARGET_NAME)'
  cfg.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.hikuzawa.kenketsulog.KenketsuWidget'
  cfg.build_settings['WRAPPER_EXTENSION'] = 'appex'
  cfg.build_settings['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  cfg.build_settings['INFOPLIST_FILE'] = 'KenketsuWidget/Info.plist'
  cfg.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'KenketsuWidget/KenketsuWidget.entitlements'
  cfg.build_settings['SWIFT_VERSION'] = '5.0'
  cfg.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  cfg.build_settings['TARGETED_DEVICE_FAMILY'] = '1,2'
  cfg.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
  cfg.build_settings['SKIP_INSTALL'] = 'YES'
  cfg.build_settings['LD_RUNPATH_SEARCH_PATHS'] = '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
  cfg.build_settings['CURRENT_PROJECT_VERSION'] = build_number
  cfg.build_settings['MARKETING_VERSION'] = build_name
  cfg.build_settings['DEVELOPMENT_TEAM'] = '6GL9NKHVDK'
  if cfg.name == 'Release' || cfg.name == 'Profile'
    cfg.build_settings['CODE_SIGN_STYLE'] = 'Manual'
    cfg.build_settings['CODE_SIGN_IDENTITY'] = 'Apple Distribution'
    cfg.build_settings['PROVISIONING_PROFILE_SPECIFIER'] = ENV.fetch('WIDGET_PROFILE_NAME', 'KenketsuLog Widget App Store')
  end
end

project.save
puts "Configured #{widget_name} + Runner App Group entitlements successfully."
