#
# Be sure to run `pod lib lint Zealot.podspec' to ensure this is a
# valid spec before submitting.
#
# Any lines starting with a # are optional, but their use is encouraged
# To learn more about a Podspec see https://guides.cocoapods.org/syntax/podspec.html
#

Pod::Spec.new do |s|
  s.name             = 'Zealot'
  # The version is defined once in Zealot/Classes/Version.swift; the SDK reports it in the `sdk` query parameter.
  version_file = File.join(__dir__, 'Zealot/Classes/Version.swift')
  sdk_version = File.read(version_file)[/static let version = "([^"]+)"/, 1]
  raise "Cannot read the SDK version from #{version_file}" if sdk_version.nil?

  s.version          = sdk_version
  s.summary          = 'App new beta version check for zealot. Learn more at https://zealot.ews.im'
  s.homepage         = 'https://zealot.ews.im'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'icyleaf' => 'icyleaf.cn@gmail.com' }
  s.source           = { :git => 'https://github.com/tryzealot/zealot-ios.git', :tag => s.version.to_s }
  s.swift_version    = '5.1'

  # Keep in sync with `platforms` in Package.swift.
  s.ios.deployment_target = '12.0'

  s.source_files = ['Zealot/Classes/**/*.swift', 'Zealot/Presentation/**/*.swift']
  s.resource_bundles = { "Zealot" => ["Zealot/Localizable/*.lproj/*.strings"] }
end
