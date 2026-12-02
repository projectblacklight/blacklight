# frozen_string_literal: true

module Blacklight
  class HeaderComponent < Blacklight::Component
    renders_one :top_bar, lambda { |component: Blacklight::TopNavbarComponent|
      component.new(blacklight_config: blacklight_config)
    }

    renders_one :search_bar, lambda { |component: Blacklight::SearchNavbarComponent|
      Blacklight::Component.new_with_document(component, document, blacklight_config: blacklight_config)
    }

    # @param [Blacklight::Configuration] blacklight_config
    # @param [Blacklight::Document, nil] document the document the current page is about (e.g. on the show page)
    def initialize(blacklight_config:, document: nil)
      @blacklight_config = blacklight_config
      assign_document(document)
    end

    attr_reader :blacklight_config, :document

    # Hack so that the default lambdas are triggered
    # so that we don't have to do c.with_top_bar() in the call.
    def before_render
      with_top_bar unless top_bar
      with_search_bar unless search_bar
    end
  end
end
