# frozen_string_literal: true

RSpec.describe Blacklight::SearchBuilder, :api do
  subject(:builder) { builder_class.new processor_chain, scope }

  let(:builder_class) { described_class }
  let(:processor_chain) { [] }
  let(:blacklight_config) { Blacklight::Configuration.new }
  let(:scope) { double blacklight_config: blacklight_config, search_state_class: nil }

  context "with default processor chain" do
    subject(:search_builder) { described_class.new scope }

    it "uses the class-level default_processor_chain" do
      expect(search_builder.processor_chain).to eq []
    end
  end

  context "with scope search_state_class" do
    let(:state_class) { Class.new(Blacklight::SearchState) }
    let(:scope) { double blacklight_config: blacklight_config, search_state_class: state_class }

    it "uses the class-level default_processor_chain" do
      expect(builder.search_state).to be_a state_class
    end
  end

  describe "#with" do
    it "sets the blacklight params" do
      params = {}
      builder.with(params)
      expect(builder.blacklight_params).to eq params
    end

    it "dups the params" do
      params = {}
      builder.with(params).where('asdf')
      expect(builder.blacklight_params).not_to eq params
      expect(builder.blacklight_params[:q]).to eq 'asdf'
      expect(params[:q]).not_to eq 'asdf'
    end
  end

  describe "#processor_chain" do
    let(:processor_chain) { [:a, :b, :c] }

    it "is mutable" do
      builder.processor_chain.insert(-1, :d)
      expect(builder.processor_chain).to contain_exactly(:a, :b, :c, :d)
    end
  end

  describe "#append" do
    let(:processor_chain) { [:a, :b, :c] }

    it "provides a new search builder with the processor chain" do
      new_builder = builder.append(:d, :e)
      expect(builder.processor_chain).to eq processor_chain
      expect(new_builder.processor_chain).not_to eq builder.processor_chain
      expect(new_builder.processor_chain).to contain_exactly(:a, :b, :c, :d, :e)
    end
  end

  describe "#except" do
    let(:processor_chain) { [:a, :b, :c, :d, :e] }

    it "provide a new search builder excepting arguments" do
      new_builder = builder.except(:b, :d, :does_not_exist)
      expect(new_builder).not_to equal(builder)
      expect(builder.processor_chain).to eq processor_chain
      expect(new_builder.processor_chain).not_to eq builder.processor_chain
      expect(new_builder.processor_chain).to contain_exactly(:a, :c, :e)
    end
  end

  describe "#to_hash" do
    it "updates if data is changed" do
      builder.merge(q: 'xyz')
      expect(builder.to_hash).to include q: 'xyz'
      builder.merge(q: 'abc')
      expect(builder.to_hash).to include q: 'abc'
    end
  end

  describe "#merge" do
    let(:processor_chain) { [:pass_through] }

    let(:builder_class) do
      Class.new(described_class) do
        def pass_through(req_params)
          req_params.replace blacklight_params
        end
      end
    end

    it "overwrites the processed parameters" do
      actual = builder.with(q: 'abc').merge(q: 'xyz')
      expect(actual[:q]).to eq 'xyz'
    end
  end

  describe "#reverse_merge" do
    let(:processor_chain) { [:pass_through] }

    let(:builder_class) do
      Class.new(described_class) do
        def pass_through(req_params)
          req_params.replace blacklight_params
        end
      end
    end

    it "provides default values for parameters" do
      actual = builder.reverse_merge(a: 1)
      expect(actual[:a]).to eq 1
    end

    it "does not overwrite the processed parameters" do
      actual = builder.with(q: 'abc').reverse_merge(q: 'xyz')
      expect(actual[:q]).to eq 'abc'
    end
  end

  describe "#processed_parameters" do
    let(:processor_chain) { [:step_1] }
    let(:builder_class) do
      Class.new(described_class) do
        def step_1(req_params)
          req_params[:step_1] = 'builder'
        end
      end
    end

    it "tries to run the processor method on the search builder" do
      builder.with(a: 1)
      expect(builder.processed_parameters).to include step_1: 'builder'
    end
  end

  describe "#blacklight_config" do
    it "gets the blacklight_config from the scope" do
      expect(builder.blacklight_config).to eq scope.blacklight_config
    end
  end

  describe "#page" do
    it "is the current user parameter page number" do
      expect(builder.with(page: 2).page).to eq 2
    end

    it "is page 1 if not page number given" do
      expect(builder.page).to eq 1
    end

    it "coerces parameters to integers" do
      expect(builder.with(page: '2b').page).to eq 2
    end

    it 'sets the page number' do
      expect(builder.page(3).page).to eq 3
    end

    it 'gracefully handles setting the page number with a nil value' do
      expect(builder.page(nil).page).to eq 1
    end
  end

  describe "#rows" do
    it "is nil if no value is set" do
      blacklight_config.default_per_page = nil
      blacklight_config.per_page = []
      expect(builder.rows).to be_nil
    end

    it "sets the number of rows" do
      expect(builder.rows(17).rows).to eq 17
    end

    it "gracefully hnadles setting the number of rows to a nil value" do
      expect(builder.rows(nil).rows).to eq 10
    end

    it "is the per_page parameter" do
      expect(builder.with(per_page: 5).rows).to eq 5
    end

    it "supports the legacy 'rows' parameter" do
      expect(builder.with(rows: 10).rows).to eq 10
    end

    it "is set to the configured default" do
      blacklight_config.default_per_page = 42
      expect(builder.rows).to eq 42
    end

    it "limits the number of rows to the configured maximum" do
      blacklight_config.max_per_page = 1000
      expect(builder.rows(1001).rows).to eq 1000
    end
  end

  describe "#sort" do
    context "when no sort parameter is given" do
      subject(:sort) { builder.send(:sort) }

      before do
        blacklight_config.default_sort_field = double(sort: 'x desc')
      end

      it "uses the default" do
        expect(sort).to eq 'x desc'
      end
    end

    context "when the user provides a sort parameter" do
      subject(:sort) { builder_with_param.send(:sort) }

      let(:builder_with_param) { builder.with(sort: 'x') }

      context "when the sort is invalid" do
        it "removes them" do
          expect(sort).to be_nil
        end
      end

      context "when the sort is valid" do
        before do
          blacklight_config.add_sort_field 'x', sort: 'x asc'
        end

        it "uses the requested sort field" do
          expect(sort).to eq 'x asc'
        end
      end
    end
  end

  describe "#facet" do
    it "is nil if no value is set" do
      expect(builder.facet).to be_nil
    end

    it "sets facet value" do
      expect(builder.facet('format').facet).to eq 'format'
    end
  end

  describe "#facet_suggestion_query" do
    it "is nil if no value is set" do
      expect(builder.facet_suggestion_query).to be_nil
    end

    it "sets facet_suggestion_query value" do
      expect(builder.facet_suggestion_query('antel').facet_suggestion_query).to eq 'antel'
    end
  end

  describe "#search_field" do
    it "uses the requested search field" do
      blacklight_config.add_search_field 'x'
      expect(builder.with(search_field: 'x').send(:search_field)).to eq blacklight_config.search_fields['x']
    end
  end

  describe "#params_changed?" do
    it "is false" do
      expect(builder.send(:params_changed?)).to be false
    end

    it "is marked as changed when with() changes" do
      builder.with(a: 1)
      expect(builder.send(:params_changed?)).to be true
    end

    it "is marked as changed when where() changes" do
      builder.where(a: 1)
      expect(builder.send(:params_changed?)).to be true
    end

    it "is marked as changed when the processor chain changes" do
      builder.append(:a)
      expect(builder.send(:params_changed?)).to be true
    end

    it "is marked as changed when merged parameters are added" do
      builder.merge(a: 1)
      expect(builder.send(:params_changed?)).to be true
    end

    it "is marked as changed when reverse merged parameters are added" do
      builder.reverse_merge(a: 1)
      expect(builder.send(:params_changed?)).to be true
    end

    it "is marked as changed when pagination changes" do
      builder.page(1)
      expect(builder.send(:params_changed?)).to be true
    end

    it "is marked as changed when rows changes" do
      builder.rows(1)
      expect(builder.send(:params_changed?)).to be true
    end

    it "is marked as changed when start offset changes" do
      builder.start(1)
      expect(builder.send(:params_changed?)).to be true
    end
  end
end
