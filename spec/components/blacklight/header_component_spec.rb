# frozen_string_literal: true

RSpec.describe Blacklight::HeaderComponent, type: :component do
  context 'with the default configuration' do
    before do
      with_controller_class(CatalogController) do
        allow(vc_test_controller).to receive_messages(current_user: nil, search_action_url: '/search')
        render_inline described_class.new(blacklight_config: CatalogController.blacklight_config)
      end
    end

    context 'with no slots' do
      it 'draws the topbar' do
        expect(page).to have_css 'nav.topbar'
        expect(page).to have_link 'Blacklight', href: '/'
      end
    end
  end

  context 'with a document' do
    let(:document) { SolrDocument.new(id: 'abc') }
    let(:blacklight_config) { CatalogController.blacklight_config.deep_copy }
    let(:search_bar_class) do
      Class.new(Blacklight::SearchBarComponent) do
        def self.name = 'DocumentAwareSearchBarComponent'

        def call
          tag.div(document&.id, id: 'context-document')
        end
      end
    end

    before do
      blacklight_config.index.search_bar_component = search_bar_class
      with_controller_class(CatalogController) do
        allow(vc_test_controller).to receive_messages(current_user: nil, search_action_url: '/search', blacklight_config: blacklight_config)
        render_inline described_class.new(blacklight_config: blacklight_config, document: document)
      end
    end

    it 'gives the search bar component the document' do
      expect(page).to have_css '#context-document', text: 'abc'
    end
  end
end
