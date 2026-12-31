# Run from the repository root with bundle exec ruby _scripts/test_meetup_archives.rb
require "jekyll"
require "nokogiri"
require "tmpdir"

Jekyll::PluginManager.require_from_bundler

def page_at(path)
  Nokogiri::HTML5(File.read("_site#{path}index.html"))
end

def links(page, selector)
  page.css("#{selector} a[href]").map { |a| a["href"] }
end

Dir.mktmpdir do |root|
  FileUtils.cp_r(%w[_config.yml _data _includes _layouts _plugins], root)
  FileUtils.mkdir_p("#{root}/_pages")
  FileUtils.cp("_pages/list-meetups.md", "#{root}/_pages")
  FileUtils.mkdir_p("#{root}/archives/images/events")
  FileUtils.cp("assets/images/default-og.png", "#{root}/archives/images/events/test.png")

  Dir.chdir(root) do
    FileUtils.mkdir_p("archives/_meetups")
    dates = %w[2022-01-01 2024-12-31 2025-01-01 2025-12-31 2026-01-01 2026-01-02]
    dates.each_with_index do |date, i|
      File.write("archives/_meetups/#{i}.md", <<~YAML)
        ---
        number: #{i}
        date: #{date}
        topic: Test #{i}
        image: test.png
        tags: [topic/accessibility]
        eventUrl: https://example.org/register
        ---
      YAML
    end

    config = Jekyll.configuration("time" => "2026-01-01 12:00:00 -0500", "quiet" => true)
    Jekyll::Site.new(config).process
    index = page_at("/events/")
    nav = 'nav[aria-label="Meetup archive"]'
    raise "today must still be upcoming" unless links(index, "#meetupsGrid h3") == %w[/events/4/ /events/5/]
    raise "registration link" unless index.at_css('#meetupsGrid a[href="https://example.org/register"]:not([tabindex])')
    raise "recent year boundary" unless links(index, "#pastMeetupsList h3") == %w[/events/3/ /events/2/]
    raise "archive years" unless links(index, nav) == %w[/events/archive/2024/ /events/archive/2022/]

    archive = page_at("/events/archive/2024/")
    oldest = page_at("/events/archive/2022/")
    raise "archive navigation" unless links(archive, nav) == %w[/events/ /events/archive/2022/]
    raise "archive boundary" unless links(archive, "#pastMeetupsList h3") == ["/events/1/"]
    raise "oldest meetup" unless links(oldest, "#pastMeetupsList h3") == ["/events/0/"]

    [index, archive, oldest].each do |page|
      page.css(".card").each do |card|
        title = card.at_css("h3 a[href]:not([tabindex])")
        thumbnail = card.at_css('.meetup-thumbnail a[tabindex="-1"][aria-hidden="true"]')
        raise "missing title or duplicate tab stop" unless title && thumbnail && thumbnail["href"] == title["href"]
        raise "topic link" unless card.at_css('a[href="/tags/topic/accessibility/"]:not([tabindex])')
      end
    end
  end
end
puts "Meetup archive checks passed"
