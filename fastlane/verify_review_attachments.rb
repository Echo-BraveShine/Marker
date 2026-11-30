# Offline regression check: do not query/delete attachments without an explicit input.
require 'fastlane'
require 'deliver'
require_relative 'lib/preserve_review_attachments'

uploader = Deliver::UploadMetadata.allocate
uploader.define_singleton_method(:options) { @test_options || {} }
version = Object.new
version.define_singleton_method(:fetch_app_store_review_detail) { raise 'No data' }
# With no attachment argument, the absent review resource must never be fetched.
uploader.send(:review_attachment_file, version)

# Explicit requests keep upstream behavior and propagate its failures.
uploader.instance_variable_set(:@test_options, { app_review_attachment_file: '/explicit/attachment.png' })
begin
  uploader.send(:review_attachment_file, version)
  raise 'Explicit attachment error was unexpectedly swallowed'
rescue RuntimeError => error
  raise unless error.message == 'No data'
end
puts 'PASS: unspecified review attachments are preserved; explicit request errors still propagate.'
