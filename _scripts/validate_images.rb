#!/usr/bin/env ruby
require "date"
require "yaml"

archives = ENV.fetch("ARCHIVES_DIR", "archives")
meetups = File.join(archives, "_meetups")
events = File.join(archives, "images/events")
abort "Meetups directory not found: #{meetups}" unless File.directory?(meetups)

checked = missing = 0
Dir.glob("#{meetups}/**/*.md").each do |file|
  # Only the opening YAML document describes the image. Ignore Markdown examples.
  header = File.read(file)[/\A---[ \t]*\r?\n(.*?)^---[ \t]*\r?$/m, 1]
  next unless header

  data = YAML.safe_load(header, permitted_classes: [Date, Time], filename: file)
  next unless data.is_a?(Hash)
  image = data["image"].to_s
  next if image.empty? || image.match?(%r{\Ahttps?://}i)

  checked += 1
  next if File.file?(File.join(events, image))

  warn "#{file}: image '#{image}' not found in #{events}/"
  missing += 1
end

abort "#{missing} meetup image reference(s) missing." if missing.positive?
puts "All #{checked} meetup image references resolve."
