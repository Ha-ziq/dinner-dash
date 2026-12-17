require "base64"
require "zlib"

module TestImage
  PNG_BYTES = Base64.decode64(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/rV8AAAAASUVORK5CYII="
  ).freeze

  # A real, black image of the given size, encoded by libvips (format: ".png", ".jpg" or ".webp").
  def self.blank(width, height, format: ".png")
    Vips::Image.black(width, height).write_to_buffer(format)
  end

  # A "pixel bomb": a PNG of a few dozen bytes that claims width x height pixels. Its header is
  # complete (with a tiny data chunk and the end marker, as libvips needs) but the pixels are missing.
  def self.pixel_bomb_png(width, height)
    chunk = ->(type, data) { [ data.bytesize ].pack("N") + type.b + data + [ Zlib.crc32(type.b + data) ].pack("N") }
    "\x89PNG\r\n\x1A\n".b + chunk.("IHDR", [ width, height, 8, 0, 0, 0, 0 ].pack("NNCCCCC")) +
      chunk.("IDAT", Zlib::Deflate.deflate("\0" * 10)) + chunk.("IEND", "")
  end
end
