# frozen_string_literal: true

module Blacklight
  module Document
    # Render the 'more like this' results from the response
    class GroupComponent < Blacklight::Component
      with_collection_parameter :group

      # @param [Blacklight::Solr::Response::Group] group
      # @param [Integer] group_limit
      # @param [Blacklight::SearchState] search_state the current search state; if not provided,
      #   a deprecation warning is emitted and +helpers.search_state+ is used.
      def initialize(group:, group_limit: -1, search_state: nil)
        @group = group
        @group_limit = group_limit
        @search_state = search_state
        return unless search_state.nil?

        Blacklight.deprecation.warn("Calling #{self.class.name}.new without search_state: is deprecated and will be required in Blacklight 10")
      end

      def before_render
        @search_state = helpers.search_state if @search_state.nil?
      end

      def grouped_documents
        helpers.render_document_index @group.docs
      end

      # Get path to a search within a grouped result set
      #
      # @param [Blacklight::Solr::Response::Group] group
      # @return [Hash]
      def add_group_facet_params_and_redirect(group)
        helpers.search_action_path(
          @search_state.add_facet_params_and_redirect(group.field, group.key)
        )
      end
    end
  end
end
