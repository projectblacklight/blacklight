# frozen_string_literal: true

module Blacklight
  class ConstraintsComponent < Blacklight::Component
    renders_many :query_constraints_area
    renders_many :facet_constraints_area
    renders_many :additional_constraints

    # Constraints are stored and used to display search history - with this method, we initialize the ConstraintsComponent
    # in a way that displays well in a table (and without a start-over button)
    def self.for_search_history(**)
      new(tag: :span, render_headers: false,
          id: nil,
          query_constraint_component: Blacklight::SearchHistoryConstraintLayoutComponent,
          facet_constraint_component_options: { layout: Blacklight::SearchHistoryConstraintLayoutComponent },
          start_over_component: nil,
          **)
    end

    # rubocop:disable Metrics/ParameterLists
    def initialize(search_state:,
                   tag: :div,
                   render_headers: true,
                   heading_classes: 'constraints-label h6 mb-0',
                   id: 'appliedParams', classes: 'clearfix constraints-container mb-2 align-items-center',
                   query_constraint_component: Blacklight::ConstraintLayoutComponent,
                   query_constraint_component_options: {},
                   facet_constraint_component: Blacklight::ConstraintComponent,
                   facet_constraint_component_options: {},
                   start_over_component: Blacklight::StartOverButtonComponent)
      @search_state = search_state
      @query_constraint_component = query_constraint_component
      @query_constraint_component_options = query_constraint_component_options
      @facet_constraint_component = facet_constraint_component
      @facet_constraint_component_options = facet_constraint_component_options
      @start_over_component = start_over_component
      @render_headers = render_headers
      @heading_classes = heading_classes
      @tag = tag
      @id = id
      @classes = classes
    end
    # rubocop:enable Metrics/ParameterLists

    # @return [String] HTML representation of query constraints
    def query_constraints
      if @search_state.query_param.present?
        render(
          @query_constraint_component.new(
            search_state: @search_state,
            value: @search_state.query_param,
            label: label,
            remove_path: remove_path,
            classes: 'query',
            **@query_constraint_component_options
          )
        )
      else
        ''.html_safe
      end + render(@facet_constraint_component.with_collection(clause_presenters.to_a, **@facet_constraint_component_options))
    end

    # @return [String] URL path to remove the current query
    def remove_path
      helpers.search_action_path(@search_state.remove_query_params)
    end

    # @return [String] HTML representation of facet constraints
    def facet_constraints
      render(@facet_constraint_component.with_collection(constraint_presenters.to_a, **@facet_constraint_component_options))
    end

    # @return [Boolean] true if search state has constraints
    def render?
      @search_state.has_constraints?
    end

    private

    # @return [String, nil] label for the search field if not the default search field
    def label
      search_field = @search_state.params[:search_field]
      helpers.label_for_search_field(search_field) unless helpers.default_search_field?(search_field)
    end

    # Yields constraint presenters for each facet value
    #
    # @yield [Blacklight::ConstraintPresenter] facet constraint presenter
    # @return [Enumerator] if no block given
    # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
    def constraint_presenters
      return to_enum(:constraint_presenters) unless block_given?

      @search_state.filters.map do |facet|
        facet_field_presenter = helpers.facet_field_presenter(facet.config, {})
        facet.each_value do |val|
          next if val.blank?

          if val.is_a?(Array)
            yield inclusive_facet_constraint_presenter(facet_field_presenter, facet.config, val, facet.key) if val.any?(&:present?)
          else
            yield facet_constraint_presenter(facet_field_presenter, facet.config, val)
          end
        end
      end
    end
    # rubocop:enable Metrics/AbcSize, Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity

    # Yields clause presenters for search clauses
    #
    # @yield [Blacklight::ClausePresenter] clause presenter
    # @return [Enumerator] if no block given
    def clause_presenters
      return to_enum(:clause_presenters) unless block_given?

      @search_state.clause_params.each do |key, clause|
        field_config = helpers.blacklight_config.search_fields[clause[:field]]
        # The search builder ignores clauses for unconfigured fields, so don't show them as constraints
        yield Blacklight::ClausePresenter.new(key, clause, field_config, helpers) if field_config
      end
    end

    # Creates a facet constraint presenter for a single facet item
    #
    # @param facet_field_presenter [Blacklight::FacetFieldPresenter] presenter for the facet field
    # @param facet_config [Blacklight::Configuration::FacetField] configuration for the facet
    # @param facet_item [String] the facet item
    # @return [Blacklight::ConstraintPresenter] constraint presenter for the facet item
    def facet_constraint_presenter(facet_field_presenter, facet_config, facet_item)
      facet_config.constraint_presenter.new(facet_item_presenter: facet_field_presenter.item_presenter(facet_item), field_label: facet_field_presenter.label)
    end

    # Creates a constraint presenter for an inclusive facet (multiple values)
    #
    # @param facet_field_presenter [Blacklight::FacetFieldPresenter] presenter for the facet field
    # @param facet_config [Blacklight::Configuration::FacetField] configuration for the facet
    # @param facet_item [Array] array of facet items
    # @param facet_field [Symbol, String] the facet field name
    # @return [Blacklight::ConstraintPresenter] constraint presenter for the inclusive facet
    def inclusive_facet_constraint_presenter(facet_field_presenter, facet_config, facet_item, facet_field)
      facet_config.constraint_presenter.new(
        facet_item_presenter: Blacklight::InclusiveFacetItemPresenter.new(facet_item, facet_config, helpers, facet_field),
        field_label: facet_field_presenter.label
      )
    end

    # Returns a heading tag for the constraints section
    #
    # @return [ActiveSupport::SafeBuffer, nil] constraints heading html
    def constraints_heading
      return unless @render_headers

      tag.h2(
        t('blacklight.search.filters.title'),
        class: @heading_classes
      )
    end
  end
end
