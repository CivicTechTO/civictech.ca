require "strscan"

# A URL can contain commas. A trailing comma ends a descriptorless
# candidate, otherwise the comma after the width or density ends it.
def srcset_urls(srcset)
  scanner = StringScanner.new(srcset)
  urls = []
  loop do
    scanner.skip(/[\s,]+/)
    url = scanner.scan(/\S+/)
    break unless url

    urls << url.sub(/,+\z/, "")
    scanner.skip(/[^,]+/) unless url.end_with?(",")
  end
  urls
end
