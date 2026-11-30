# Offline verification using the installed deliver implementation.
require 'fastlane'
require 'deliver'
require 'deliver/app_screenshot'

root = File.expand_path('..', __dir__)
counts = Hash.new(0)
Dir.glob(File.join(root, 'store-listings/{ios,macos}/deliver/screenshots/*/*.png')).each do |path|
  expected = if File.basename(path).start_with?('ios-iphone-')
               'APP_IPHONE_61'
             elsif File.basename(path).start_with?('ios-ipad-')
               'APP_IPAD_PRO_3GEN_129'
             else
               'APP_DESKTOP'
             end
  screenshot = Deliver::AppScreenshot.new(path, File.basename(File.dirname(path)))
  raise "Wrong device group for #{path}: #{screenshot.display_type}" unless screenshot.display_type == expected
  counts[expected] += 1
end
raise "Incomplete screenshot groups: #{counts}" unless counts == {
  'APP_IPHONE_61' => 56, 'APP_IPAD_PRO_3GEN_129' => 56, 'APP_DESKTOP' => 56
}
puts "PASS: deliver recognises all 168 screenshots in their expected Apple device groups."
