# frozen_string_literal: true

# Writes a Markdown copy of each page next to its HTML in the built site, so
# agents can read the site without parsing the layout: /about/ gets
# /about/index.md, each post /YYYY/MM/DD/slug/ gets .../slug/index.md, and the
# home page gets /index.md, a list of the posts. The HTML is left untouched.
#
# Runs after the GitHub Pages build (.github/workflows/pages.yml). It reads
# markdown-sources.json, which Jekyll renders so that URLs come from Jekyll
# itself, and removes that file from the output when it's done.
#
# Usage: ruby _scripts/agent_markdown.rb [SOURCE_DIR] [SITE_DIR]

require "json"

source_dir = File.expand_path(ARGV[0] || ".")
site_dir = File.expand_path(ARGV[1] || "_site")
map_path = File.join(site_dir, "markdown-sources.json")
map = JSON.parse(File.read(map_path, encoding: "UTF-8"))
site = map.fetch("site")

# Strip the front matter and Liquid's raw markers, and make root-relative links
# absolute so a copy still works once it's out of the site.
def body_of(path, site)
  text = File.read(path, encoding: "UTF-8")
  text = text.sub(/\A---\s*\n.*?\n---\s*\n/m, "")
  text = text.gsub(/\{%-?\s*(?:end)?raw\s*-?%\}\n?/, "")
  text = text.gsub(/(\]\(|\b(?:src|href)=["'])\/(?!\/)/) { "#{Regexp.last_match(1)}#{site}/" }
  text.strip
end

posts = []
map.fetch("pages").each do |page|
  url = page.fetch("url")
  canonical = "#{site}#{url}"
  header = ["# #{page.fetch('title')}", ""]
  header << "#{page['date']} · #{canonical}" if page["date"]
  header << canonical unless page["date"]
  markdown = (header + ["", body_of(File.join(source_dir, page.fetch("source")), site), ""]).join("\n")

  dir = File.join(site_dir, url)
  abort "no HTML page at #{url}" unless File.file?(File.join(dir, "index.html"))
  File.write(File.join(dir, "index.md"), markdown)
  posts << page if page["date"]
end

home = ["# #{map.fetch('title')}", "", "> #{map.fetch('description')}", "",
        "#{site}/", "", "## Posts", ""]
posts.each { |p| home << "- #{p['date']}: [#{p['title']}](#{site}#{p['url']}index.md)" }
File.write(File.join(site_dir, "index.md"), home.join("\n") + "\n")

File.delete(map_path)
puts "Wrote #{posts.size + 2} Markdown pages"
