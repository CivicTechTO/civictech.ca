require_relative "srcset"

expected = ["/events/toronto,ontario.webp", "/events/large.webp"]
[
  "/events/toronto,ontario.webp 345w, /events/large.webp 690w",
  "/events/toronto,ontario.webp 1x,/events/large.webp 2x",
  "/events/toronto,ontario.webp, /events/large.webp 2x"
].each do |srcset|
  actual = srcset_urls(srcset)
  abort "Expected #{expected.inspect} from #{srcset.inspect}, got #{actual.inspect}" unless actual == expected
end
puts "Responsive image URL checks passed."
