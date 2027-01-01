# Run after make generate and bundle exec jekyll build.
require "jekyll"
require "nokogiri"
require "set"
require "uri"
require_relative "srcset"

site = Jekyll::Site.new(Jekyll.configuration("quiet" => true))
site.read
meetups = site.collections.fetch("meetups").docs
abort "No published meetups in the archive" if meetups.empty?

errors = []
links = {}
images = Set.new
targets = {}
Dir.glob("#{site.dest}/**/*.html").each do |file|
  page = Nokogiri::HTML(File.read(file))
  anchors = page.css("a[href]").map { |a| a["href"] }.to_set
  links[file] = anchors if file.start_with?("#{site.dest}/events/")
  images << file if page.at_css('aside img[src]:not([src=""])')

  refs = anchors.to_a
  page.css("img, source[srcset]").each do |image|
    refs << image["src"] if image["src"]
    refs.concat(srcset_urls(image["srcset"])) if image["srcset"]
  end

  # Jekyll emits root-relative links. Check each destination once, keeping
  # a referring page for diagnostics. Never fetch external URLs.
  refs.each do |ref|
    next unless ref&.start_with?("/") && !ref.start_with?("//")
    path = URI::DEFAULT_PARSER.unescape(ref.split(/[?#]/, 2).first)
    targets[path] ||= file.delete_prefix("#{site.dest}/")
  end
end

targets.each do |path, source|
  destination = File.join(site.dest, File.expand_path(path, "/"))
  next if File.file?(destination) || File.file?(File.join(destination, "index.html"))

  errors << "#{source}: broken destination #{path}"
end

# Older meetups must be reachable through a year linked from the main listing.
listing = links.fetch(File.join(site.dest, "events/index.html"), Set.new)
past_links = listing.dup
listing.grep(%r{\A/events/archive/\d{4}/\z}).each do |year|
  past_links.merge(links.fetch(File.join(site.dest, year, "index.html"), Set.new))
end
past, upcoming = meetups.partition { |event| event.date.to_date < site.time.to_date }
past.each do |event|
  errors << "Meetup missing from listings: #{event.url}" unless past_links.include?(event.url)
end
upcoming.sort_by(&:date).first(3).each do |event|
  errors << "events/index.html: missing meetup #{event.url}" unless listing.include?(event.url)
end

profiles = %w[people venues].flat_map { |name| site.collections.fetch(name).docs }
                             .to_h { |doc| [doc.relative_path, doc.url] }
meetups.each do |event|
  file = event.destination(site.dest)
  unless links.key?(file)
    errors << "#{event.relative_path}: missing page #{event.url}"
    next
  end
  if !event.data["image"].to_s.empty? && !images.include?(file)
    errors << "#{event.url}: missing meetup image"
  end

  # Only expect links for published profiles. Some names are plain text.
  { "speakers" => "people", "venue" => "venues" }.each do |field, collection|
    Array(event.data[field]).each do |value|
      name = value.to_s.delete_prefix("[[").delete_suffix("]]")
      url = profiles["_#{collection}/#{name}.md"]
      errors << "#{event.url}: missing #{field} link to #{url}" if url && !links[file].include?(url)
    end
  end
end

abort errors.join("\n") unless errors.empty?
puts "Checked #{targets.size} local destinations and #{meetups.size} published meetups."
