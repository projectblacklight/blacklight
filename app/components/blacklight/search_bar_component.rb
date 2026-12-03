# frozen_string_literal: true

module Blacklight
  class SearchBarComponent < Blacklight::Component
    renders_one :append
    renders_one :prepend
    renders_one :search_button
    renders_many :before_input_groups

    # @param [String] url the url to submit the search form to
    # @param [Blacklight::SearchState] search_state the current search state; if not provided,
    #   a deprecation warning is emitted and +helpers.search_state+ is used.
    # @param [Hash] params the hidden params to carry through the search form (kept for backwards compatibility);
    #   derived from +search_state+ when not provided.
    # rubocop:disable Metrics/ParameterLists
    def initialize(
      url:, search_state: nil, params: nil,
      advanced_search_url: nil,
      classes: %w[search-query-form col-md-12 col-lg-8], prefix: nil,
      method: 'GET', q: nil, query_param: :q,
      search_field: nil, autocomplete_path: nil,
      autofocus: nil, i18n: { scope: 'blacklight.search.form' },
      form_options: {}, document: nil
    )
      @url = url
      @advanced_search_url = advanced_search_url
      @search_state = search_state
      @q = q
      @query_param = query_param
      @search_field = search_field
      Blacklight.deprecation.warn("Calling #{self.class.name}.new without search_state: is deprecated and will be required in Blacklight 10") if search_state.nil?
      params ||= search_state&.params_for_search&.except(:qt)
      assign_params(params) if params
      @prefix = prefix
      @classes = classes
      @method = method
      @autocomplete_path = autocomplete_path
      @autofocus = autofocus
      @i18n = i18n
      @form_options = form_options
      assign_document(document)
    end
    # rubocop:enable Metrics/ParameterLists

    # @return [Blacklight::Document, nil] the document the current page is about (e.g. on the show page)
    attr_reader :document

    def before_render
      @search_state ||= helpers.search_state
      assign_params(@search_state.params_for_search.except(:qt)) if @params.nil?
    end

    def autocomplete_path
      return nil unless blacklight_config.autocomplete_enabled

      @autocomplete_path
    end

    def autofocus
      if @autofocus.nil?
        blacklight_config.enable_search_bar_autofocus &&
          controller.is_a?(Blacklight::Catalog) &&
          controller.action_name == "index" &&
          !controller.has_search_parameters?
      else
        @autofocus
      end
    end

    def search_fields
      @search_fields ||= blacklight_config.search_fields.values
                                          .select { |field_def| helpers.should_render_field?(field_def) }
                                          .collect { |field_def| [helpers.label_for_search_field(field_def.key), field_def.key] }
    end

    def advanced_search_enabled?
      blacklight_config.advanced_search.enabled
    end

    def rounded_border_class
      return 'rounded-0' if search_fields.length > 1

      'rounded-start'
    end

    private

    def assign_params(params)
      @q ||= params[:q]
      @search_field ||= params[:search_field]
      @params = params.except(:q, :search_field, :utf8, :page)
    end

    def blacklight_config
      helpers.blacklight_config
    end

    def scoped_t(key, **args)
      t(key, default: t(key, scope: 'blacklight.search.form'), **@i18n, **args)
    end
  end
end
