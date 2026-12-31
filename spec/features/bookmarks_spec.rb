# frozen_string_literal: true

RSpec.describe "Bookmarks" do
  before do
    # Prevent any existing bookmarks from interfering
    Bookmark.delete_all
  end

  describe "navigating from the homepage" do
    it "has a link to the history page" do
      sign_in 'user1'
      visit root_path
      click_on 'Bookmarks'
      expect(page).to have_text 'You have no bookmarks'
    end
  end

  it "clears bookmarks" do
    visit solr_document_path('2007020969')
    click_on 'Bookmark'
    click_on 'Bookmarks'
    click_on 'Clear Bookmarks'
    expect(page).to have_text 'Cleared your bookmarks.'
    expect(page).to have_text 'You have no bookmarks'
  end

  it "goes to the last page of bookmarks when the current page no longer exists" do
    %w[2007020969 2009373513].each do |id|
      visit solr_document_path(id)
      click_on 'Bookmark'
    end
    visit bookmarks_path(per_page: 1, page: 2)
    click_on 'Remove bookmark'

    expect(page).to have_current_path(bookmarks_path(page: 1, per_page: 1))
    expect(page).to have_text 'Successfully removed bookmark.'
    expect(page).to have_button 'Remove bookmark', count: 1
  end

  it "add and remove bookmarks from search results" do
    sign_in 'user1'
    visit root_path
    fill_in "q", with: 'Sumadhvavijayaḥ'
    click_on 'search'
    click_on 'Bookmark'
    expect(page).to have_text 'Successfully added bookmark.'
    fill_in "q", with: 'Sumadhvavijayaḥ'
    click_on 'search'
    click_on 'Remove bookmark'
    expect(page).to have_text 'Successfully removed bookmark.'
  end

  it "adds and delete bookmarks from the show page" do
    sign_in 'user1'
    visit solr_document_path('2007020969')
    click_on 'Bookmark'
    click_on 'Remove bookmark'
    expect(page).to have_text 'Successfully removed bookmark.'
  end

  context 'when bookmark_icon_component is set to nil' do
    let!(:default_bookmark_icon_component) { CatalogController.blacklight_config.bookmark_icon_component }

    before do
      CatalogController.blacklight_config.bookmark_icon_component = nil
    end

    after do
      CatalogController.blacklight_config.bookmark_icon_component = default_bookmark_icon_component
    end

    it 'shows bookmarks as checkboxes', :js do
      visit solr_document_path('2007020969')
      check 'Bookmark'

      visit solr_document_path('2007020969')
      expect(page).to have_css('input[type="checkbox"][checked]')
      uncheck 'In Bookmarks'
    end
  end

  it "adds bookmarks after a user logs in" do
    visit solr_document_path('2007020969')
    click_on 'Bookmark'
    sign_in 'user1'
    visit bookmarks_path
    expect(page).to have_button("Remove bookmark")
    expect(page).to have_text("Strong Medicine speaks")
  end

  it "cites items in bookmarks" do
    visit solr_document_path('2007020969')
    click_on 'Bookmark'
    click_on 'Bookmarks'
    click_on 'Cite'
    expect(page).to have_text 'Strong Medicine speaks'
  end

  it "cites all items in current bookmarks" do
    visit solr_document_path('2009373513') # Ci an zhou bian
    click_on 'Bookmark'

    visit solr_document_path('2007020969') # Strong Medicine speaks
    click_on 'Bookmark'

    visit "/bookmarks?per_page=1"
    expect(page).to have_text 'Strong Medicine speaks'
    expect(page).to have_no_text 'Ci an zhou bian'

    click_on 'Cite'
    expect(page).to have_text 'Strong Medicine speaks'
    expect(page).to have_text 'Ci an zhou bian'
  end

  context "when the bookmark icon is configured (default)" do
    it 'shows bookmark icon', :js do
      visit solr_document_path('2007020969')
      expect(page).to have_css('.blacklight-icons-bookmark')
      find('.blacklight-icons-bookmark').click

      expect(find('.toggle-bookmark-input', visible: false)).to be_checked
      find('.blacklight-icons-bookmark').click
    end
  end

  context "without bookmark navbar element" do
    let!(:default_nav_partials) { CatalogController.blacklight_config.navbar.partials }

    before do
      CatalogController.blacklight_config.navbar.partials = CatalogController.blacklight_config.navbar.partials.except(:bookmark)
    end

    after do
      CatalogController.blacklight_config.navbar.partials = default_nav_partials
    end

    it 'adds and removes bookmarks', :js do
      visit solr_document_path('2007020969')
      expect(page).to have_css('.blacklight-icons-bookmark')
      expect(page).to have_no_css('#bookmarks_nav')
      find('.blacklight-icons-bookmark').click

      expect(page).to have_text 'In Bookmarks'

      visit solr_document_path('2007020969')
      expect(find('.toggle-bookmark-input', visible: false)).to be_checked
      find('.blacklight-icons-bookmark').click
    end
  end
end
