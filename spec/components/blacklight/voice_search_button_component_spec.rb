# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Blacklight::VoiceSearchButtonComponent, type: :component do
  let(:blacklight_config) { Blacklight::Configuration.new(voice_search_enabled: voice_search_enabled) }

  before do
    allow(vc_test_controller).to receive(:blacklight_config).and_return(blacklight_config)
    render_inline(described_class.new(text: 'Search by voice'))
  end

  context 'when voice search is enabled' do
    let(:voice_search_enabled) { true }

    it 'renders a hidden button for JavaScript to reveal' do
      expect(page).to have_button('Search by voice', type: 'button', class: 'voice-search-btn', visible: :hidden)
      expect(page).to have_css('button[hidden][data-blacklight-voice-search][aria-pressed="false"] .blacklight-icons-mic',
                               visible: :hidden)
      expect(page).to have_css('button .blacklight-icons-mic_fill', visible: :hidden)
    end
  end

  context 'when voice search is disabled' do
    let(:voice_search_enabled) { false }

    it 'renders nothing' do
      expect(page).to have_no_button(visible: :all)
    end
  end
end
