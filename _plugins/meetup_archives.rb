# frozen_string_literal: true

module Jekyll
  class MeetupArchives < Generator
    def generate(site)
      index = site.pages.find { |page| page.url == "/events/" }
      return unless index

      today = site.time.to_date
      meetups = site.collections.fetch("meetups").docs.sort_by(&:date)
      upcoming, past = meetups.partition { |event| event.date.to_date >= today }

      # Keep whole calendar years together as the index rolls over each January.
      recent, older = past.reverse.partition { |event| event.date.year >= today.year - 1 }
      by_year = older.group_by { |event| event.date.year }
      index.data["upcoming_meetups"] = upcoming
      index.data["past_meetups"] = recent
      index.data["archive_years"] = by_year.keys

      by_year.each do |year, events|
        # Keep year pages separate from the numeric /events/:number/ permalinks.
        archive = PageWithoutAFile.new(site, site.source, "events/archive/#{year}", "index.html")
        archive.data.merge!(
          "layout" => "meetups",
          "title" => "Meetups in #{year}",
          "archive_year" => year,
          "archive_years" => by_year.keys,
          "past_meetups" => events
        )
        site.pages << archive
      end
    end
  end
end
