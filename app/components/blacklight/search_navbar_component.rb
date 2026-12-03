# frozen_string_literal: true

module Blacklight
  class SearchNavbarComponent < Blacklight::Component
    # @param [Blacklight::Configuration] blacklight_config
    # @param [Blacklight::Document, nil] document the document the current page is about (e.g. on the show page)
    def initialize(blacklight_config:, document: nil)
      @blacklight_config = blacklight_config
      assign_document(document)
    end

    attr_reader :blacklight_config, :document

    delegate :container_classes, to: :helpers

    def search_bar
      render search_bar_component
    end

    def search_bar_component
      Blacklight::Component.new_with_document(
        search_bar_component_class,
        document,
        url: helpers.search_action_url,
        advanced_search_url: helpers.search_action_url(action: 'advanced_search'),
        search_state: helpers.search_state,
        params: helpers.search_state.params_for_search.except(:qt),
        autocomplete_path: suggest_index_catalog_path
      )
    end

    def search_bar_component_class
      view_config&.search_bar_component || Blacklight::SearchBarComponent
    end

    def view_config
      blacklight_config&.view_config(helpers.document_index_view_type)
    end
  end
end
