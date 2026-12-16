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

  context 'when a subclass assigns @document before calling super' do
    let(:document) { SolrDocument.new(id: 'abc') }
    let(:subclass) do
      Class.new(described_class) do
        def self.name = 'EarlyDocumentHeaderComponent'

        def initialize(record:, **)
          @document = record
          super(**)
        end
      end
    end

    before do
      allow(Blacklight.deprecation).to receive(:warn)
    end

    it 'keeps the subclass document and warns' do
      component = subclass.new(blacklight_config: CatalogController.blacklight_config, record: document)
      expect(component.document).to eq document
      expect(Blacklight.deprecation).to have_received(:warn).with(/EarlyDocumentHeaderComponent assigns @document before calling super/)
    end

    it 'uses the document passed to super when there is one' do
      other = SolrDocument.new(id: 'xyz')
      component = subclass.new(blacklight_config: CatalogController.blacklight_config, record: document, document: other)
      expect(component.document).to eq other
    end
  end
end
