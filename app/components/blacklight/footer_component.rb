# frozen_string_literal: true

module Blacklight
  class FooterComponent < Blacklight::Component
    delegate :application_name, to: :helpers

    def app_version
      "#{application_name} v#{Blacklight::VERSION}"
    end
  end
end
