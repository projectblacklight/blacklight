# frozen_string_literal: true

RSpec.describe Blacklight::Configuration::FacetField do
  subject(:facet_field) { described_class.new }

  describe '#normalize!' do
    context 'with existing properties' do
      let(:expected_presenter) { double }
      let(:expected_component) { double }

      before do
        facet_field.presenter = expected_presenter
        facet_field.component = expected_component
      end

      it 'preserves existing properties' do
        facet_field.normalize!

        expect(facet_field.presenter).to eq expected_presenter
        expect(facet_field.component).to eq expected_component
      end
    end

    it 'adds a default presenter and component' do
      facet_field.normalize!

      expect(facet_field.presenter).to eq Blacklight::FacetFieldPresenter
      expect(facet_field.component).to eq Blacklight::Facets::ListComponent
    end

    context 'when component is set to true' do
      before do
        facet_field.component = true
      end

      it 'casts to the default component' do
        facet_field.normalize!

        expect(facet_field.component).to eq Blacklight::Facets::ListComponent
      end
    end
  end
end
