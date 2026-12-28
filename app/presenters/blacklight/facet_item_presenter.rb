# frozen_string_literal: true

module Blacklight
  class FacetItemPresenter
    attr_reader :facet_item, :facet_config, :view_context, :search_state

    delegate :key, to: :facet_config

    # @overload initialize(facet_item, facet_config, view_context, search_state = view_context.search_state)
    #   @param [Blacklight::Solr::Response::Facets::FacetItem, String] facet_item
    #   @param [Blacklight::Configuration::FacetField] facet_config
    #   @param [#search_action_path,#facet_field_presenter] view_context
    #   @param [Blacklight::SearchState] search_state
    # @overload initialize(facet_item, facet_config, view_context, facet_field, search_state = view_context.search_state)
    #   @deprecated the facet_field argument is unused. The name of the facet field is available as facet_config.key
    def initialize(facet_item, facet_config, view_context, *args)
      raise ArgumentError, "wrong number of arguments (given #{args.length + 3}, expected 3..5)" if args.length > 2

      # The deprecated facet_field argument is the field name, so it can be told apart from a search_state
      if args.length == 2 || args.first.is_a?(String) || args.first.is_a?(Symbol)
        Blacklight.deprecation.warn("Passing facet_field to #{self.class}.new is deprecated and the argument is unused. " \
                                    "The name of the facet field is available as facet_config.key")
        args.shift
      end

      @facet_item = facet_item
      @facet_config = facet_config
      @view_context = view_context
      @search_state = args.empty? ? view_context.search_state : args.first
    end

    def hits
      return unless @facet_item.respond_to? :hits

      @facet_item.hits
    end

    def items
      return unless @facet_item.respond_to? :items

      @facet_item.items
    end

    ##
    # Check if the query parameters have the given facet field with the
    # given value.
    def selected?
      search_state.filter(facet_config).include?(value)
    end

    ##
    # Get the displayable version of a facet's value
    #
    # @return [String]
    # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
    def label
      label_value = if facet_item.respond_to? :label
                      facet_item.label
                    else
                      value
                    end

      if facet_config.helper_method
        view_context.public_send(facet_config.helper_method, label_value)
      elsif facet_config.query && facet_config.query[label_value]
        facet_config.query[label_value][:label]
      elsif value == Blacklight::SearchState::FilterField::MISSING
        I18n.t("blacklight.search.facets.missing")
      elsif facet_config.date
        localization_options = facet_config.date == true ? {} : facet_config.date
        I18n.l(Time.zone.parse(label_value), **localization_options)
      else
        label_value.to_s
      end
    end
    # rubocop:enable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity

    def value
      if facet_item.respond_to? :value
        facet_item.value
      else
        facet_item
      end
    end

    def href(path_options = {})
      if selected?
        remove_href
      else
        add_href(path_options)
      end
    end

    # @private
    def remove_href(path = search_state)
      view_context.search_action_path(path.filter(facet_config.key).remove(facet_item))
    end

    # @private
    # rubocop:disable Metrics/AbcSize
    def add_href(path_options = {})
      if facet_config.url_method
        view_context.public_send(facet_config.url_method, facet_config.key, facet_item)
      else
        view_context.search_action_path(search_state.add_facet_params_and_redirect(facet_config.key, facet_item).merge(path_options))
      end
    end
    # rubocop:enable Metrics/AbcSize
  end
end
