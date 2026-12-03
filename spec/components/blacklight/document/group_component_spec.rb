# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Blacklight::Document::GroupComponent, type: :component do
  subject(:component) { described_class.new(group: group, search_state: search_state, **attr) }

  let(:attr) { {} }
  let(:search_state) { Blacklight::SearchState.new({ q: 'abc' }, CatalogController.blacklight_config) }
  let(:view_context) { vc_test_controller.view_context }
  let(:docs) { 10.times.map { SolrDocument.new } }

  let(:group) do
    instance_double(Blacklight::Solr::Response::Group, key: 'group1', field: 'group_field', total: 15, docs: docs)
  end

  before do
    # Every call to view_context returns a different object. This ensures it stays stable.
    allow(vc_test_controller).to receive_messages(view_context: view_context)
    allow(view_context).to receive(:render_document_index).with(docs).and_return('results')
  end

  context 'with the default limit' do
    before { render_inline component }

    it 'renders the group with a header' do
      expect(page).to have_css 'div.group'
      expect(page).to have_css 'h2', text: 'group1'
      expect(page).to have_no_link 'more'
    end

    it 'renders the group documents' do
      expect(page).to have_text 'results'
    end
  end

  context 'with a limit applied' do
    let(:attr) { { group_limit: 5 } }

    before { render_inline component }

    it 'renders a control to see more results using the search state' do
      expect(page).to have_link 'more', href: /q=abc/
      expect(page).to have_link 'more', href: /f%5Bgroup_field%5D%5B%5D=group1/
    end
  end

  context 'without a search_state' do
    subject(:component) { described_class.new(group: group, group_limit: 5) }

    before do
      allow(Blacklight.deprecation).to receive(:warn)
      allow(view_context).to receive(:search_state).and_return(search_state)
      render_inline component
    end

    it 'warns and falls back to helpers.search_state' do
      expect(Blacklight.deprecation).to have_received(:warn).with(/without search_state/)
      expect(page).to have_link 'more', href: /q=abc/
    end
  end
end
