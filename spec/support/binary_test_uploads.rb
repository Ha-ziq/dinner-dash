# Rack::Test (and Capybara's rack_test driver, which builds uploads through it) reads an uploaded
# file in text mode unless told it is binary. On Windows text mode stops at the first \x1A byte, and
# every PNG has one in its signature, so test uploads arrived cut off at 5 bytes. Browsers always
# send files byte for byte, so test uploads are binary by default too.
module BinaryTestUploads
  def initialize(content, content_type = "text/plain", binary = true, **options)
    super
  end
end

Rack::Test::UploadedFile.prepend(BinaryTestUploads)
