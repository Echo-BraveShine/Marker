# Keep the upload confirmation readable in browsers with restricted file:// access.
# Only the HTML preview is modified; uploaded screenshots keep their original PNGs.
require 'base64'
require 'cgi'
require 'tmpdir'
require 'deliver/html_generator'

module MarkerInlinePreviewImages
  def self.inline_file(path)
    html = File.read(path)
    root = File.dirname(File.expand_path(path))
    cache = {}
    Dir.mktmpdir('marker-preview-') do |temporary|
      html = html.gsub(/(<img\b[^>]*\bsrc=")([^"]+)(")/i) do
        prefix, source, suffix = Regexp.last_match.captures
        next Regexp.last_match[0] if source.start_with?('data:', 'https:', 'http:')

        encoded = cache[source] ||= begin
          original = File.expand_path(CGI.unescapeHTML(source), root)
          raise "Preview screenshot missing: #{original}" unless File.file?(original)

          thumbnail = File.join(temporary, "#{cache.length}.jpg")
          converted = File.executable?('/usr/bin/sips') && system(
            '/usr/bin/sips', '-Z', '960', '-s', 'format', 'jpeg',
            '-s', 'formatOptions', '80', original, '--out', thumbnail,
            out: File::NULL, err: File::NULL
          )
          image, mime = converted ? [thumbnail, 'image/jpeg'] : [original, 'image/png']
          "data:#{mime};base64,#{Base64.strict_encode64(File.binread(image))}"
        end
        "#{prefix}#{encoded}#{suffix}"
      end
    end
    File.write(path, html)
    path
  end

  def render(*args)
    path = super
    MarkerInlinePreviewImages.inline_file(path)
  end
end

unless Deliver::HtmlGenerator.ancestors.include?(MarkerInlinePreviewImages)
  Deliver::HtmlGenerator.prepend(MarkerInlinePreviewImages)
end
