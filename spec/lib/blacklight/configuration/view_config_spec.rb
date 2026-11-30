# frozen_string_literal: true

RSpec.describe Blacklight::Configuration::ViewConfig do
  subject(:view_config) { described_class.new(key: key, label: label) }

  let(:key) { 'my_view' }
  let(:label) { 'some label' }

  describe '#display_label' do
    it "looks up the label to display for the given document and field" do
      allow(I18n).to receive(:t).with(:'blacklight.search.view_title.my_view', default: [:'blacklight.search.view.my_view', label, nil, "My view"]).and_return('x')
      expect(view_config.display_label).to eq 'x'
    end
  end
end
