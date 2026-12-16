# frozen_string_literal: true

module Blacklight
  # A button that fills in the search field using the browser's SpeechRecognition API.
  # It is rendered hidden, and revealed by JavaScript when the browser supports speech recognition.
  class VoiceSearchButtonComponent < Blacklight::Component
    def initialize(text:)
      @text = text
    end

    def call
      tag.button(class: 'btn btn-outline-secondary voice-search-btn', type: 'button', hidden: true,
                 title: @text, data: { blacklight_voice_search: true }, aria: { label: @text, pressed: false }) do
        safe_join([render(Blacklight::Icons::MicComponent.new), render(Blacklight::Icons::MicFillComponent.new)])
      end
    end

    def render?
      helpers.blacklight_config.voice_search_enabled
    end
  end
end
