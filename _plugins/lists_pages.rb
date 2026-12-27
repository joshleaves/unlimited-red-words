module Jekyll
  # Generates /lists/<key>/ pages, one per _data/lists/*.yml file.
  class ListsPageGenerator < Generator
    safe true
    priority :low

    def generate(site)
      data = site.data['lists'] || {}
      data.each do |key, list|
        next unless list.is_a?(Hash) && list['name']
        site.pages << ListsPage.new(site, site.source, "lists/#{key}", key, list)
      end
    end
  end

  class ListsPage < Page
    def initialize(site, base, dir, key, list)
      @site = site
      @base = base
      @dir = dir
      @name = 'index.html'
      @data = {}
      self.process(@name)
      self.data['layout'] = 'lists-single'
      self.data['title'] = list['name']
      self.data['list_key'] = key
      self.data['list_name'] = list['name']
      self.data['list_icon'] = list['icon']
    end
  end
end
