# frozen_string_literal: true

require "rails_helper"

RSpec.describe(NameRank, type: :model) do
  # Every rank here is built with a display_name that differs from its name, so
  # each example proves which column the option label comes from.
  let(:name_group) { create(:name_group) }

  def build_rank(name, sort_order, deprecated: false, cultivar: false)
    create(
      :name_rank,
      name: name,
      display_name: "#{name} display",
      sort_order: sort_order,
      deprecated: deprecated,
      cultivar: cultivar,
      name_group: name_group,
    )
  end

  let!(:regnum) { build_rank("Regnum", 10) }
  let!(:familia) { build_rank("Familia", 20) }
  let!(:genus) { build_rank("Genus", 30) }
  let!(:species) { build_rank("Species", 40) }
  let!(:varietas) { build_rank("Varietas", 50) }
  let!(:unranked) { build_rank("[unranked]", 60) }
  let!(:infraspecies) { build_rank("[infraspecies]", 70) }
  let!(:deprecated_forma) { build_rank("Forma", 80, deprecated: true) }

  describe "#below_family?" do
    it "is true for a rank sorted below family" do
      expect(genus).to(be_below_family)
      expect(species).to(be_below_family)
    end

    it "is false for the family rank itself" do
      expect(familia).not_to(be_below_family)
    end

    it "is false for a rank sorted above family" do
      expect(regnum).not_to(be_below_family)
    end

    context "when there is no family rank" do
      before { described_class.where(name: "Familia").delete_all }

      it "is false instead of raising" do
        expect { genus.below_family? }.not_to(raise_error)
        expect(genus).not_to(be_below_family)
      end

      it "lets #parent fall back to no parent" do
        expect(genus.parent).to(be_a(NoParent))
      end

      it "lets .options_for_category return rank options instead of raising" do
        scientific = create(:name_category, valid_names: [ "scientific" ])

        expect { described_class.options_for_category(scientific, genus) }
          .not_to(raise_error)
      end
    end
  end

  describe ".below_family_options" do
    subject(:options) { described_class.below_family_options }

    it "labels each option with the rank name, not the display name" do
      expect(options).to(eq([
        [ "Genus", genus.id ],
        [ "Species", species.id ],
        [ "Varietas", varietas.id ],
        [ "[unranked]", unranked.id ],
        [ "[infraspecies]", infraspecies.id ]
      ]))
    end

    it "excludes ranks at or above family" do
      expect(options.collect(&:first)).not_to(include("Familia", "Regnum"))
    end

    it "excludes deprecated ranks" do
      expect(options.collect(&:first)).not_to(include("Forma"))
    end

    it "excludes ranks flagged cultivar" do
      build_rank("Cultivar", 45, cultivar: true)

      expect(options.collect(&:first)).not_to(include("Cultivar"))
    end
  end

  describe ".above_family_options" do
    subject(:options) { described_class.above_family_options }

    it "labels each option with the rank name, not the display name" do
      expect(options).to(eq([
        [ "Regnum", regnum.id ],
        [ "Familia", familia.id ]
      ]))
    end

    it "excludes ranks below family" do
      expect(options.collect(&:first)).not_to(include("Genus", "Species"))
    end
  end

  describe ".cultivar_options" do
    subject(:options) { described_class.cultivar_options }

    let!(:cultivar_rank) { build_rank("Cultivar", 45, cultivar: true) }
    let!(:deprecated_cultivar_rank) { build_rank("Old cultivar", 46, deprecated: true, cultivar: true) }

    it "offers only the ranks flagged cultivar, labelled with the rank name" do
      expect(options).to(eq([ [ "Cultivar", cultivar_rank.id ] ]))
    end

    it "excludes ranks not flagged cultivar" do
      expect(options.collect(&:first)).not_to(include("Species", "Varietas", "[unranked]"))
    end

    it "excludes deprecated cultivar ranks" do
      expect(options.collect(&:first)).not_to(include("Old cultivar"))
    end
  end

  describe ".cultivar_hybrid_options" do
    subject(:options) { described_class.cultivar_hybrid_options }

    let!(:cultivar_rank) { build_rank("Cultivar", 45, cultivar: true) }

    it "offers only the ranks flagged cultivar, labelled with the rank name" do
      expect(options).to(eq([ [ "Cultivar", cultivar_rank.id ] ]))
    end
  end

  describe ".options_for_category" do
    let(:scientific) { create(:name_category, valid_names: [ "scientific" ]) }

    it "uses the below-family options when the current rank is below family" do
      options = described_class.options_for_category(scientific, species)

      expect(options).to(eq(described_class.below_family_options))
      expect(options.collect(&:first)).to(include("Genus", "Species"))
    end

    it "uses the above-family options when the current rank is family" do
      options = described_class.options_for_category(scientific, familia)

      expect(options).to(eq(described_class.above_family_options))
      expect(options.collect(&:first)).to(eq([ "Regnum", "Familia" ]))
    end

    context "with a cultivar rank" do
      let!(:cultivar_rank) { build_rank("Cultivar", 45, cultivar: true) }

      it "offers only cultivar ranks for a cultivar name" do
        cultivar = create(:name_category, name: NameCategory::CULTIVAR_CATEGORY)

        expect(described_class.options_for_category(cultivar, species))
          .to(eq([ [ "Cultivar", cultivar_rank.id ] ]))
      end

      it "offers only cultivar ranks for a cultivar hybrid name" do
        cultivar_hybrid = create(:name_category, name: NameCategory::CULTIVAR_HYBRID_CATEGORY)

        expect(described_class.options_for_category(cultivar_hybrid, species))
          .to(eq([ [ "Cultivar", cultivar_rank.id ] ]))
      end
    end
  end

  describe ".options" do
    it "still labels each option with the display name" do
      expect(described_class.options).to(eq([
        [ "Regnum display", regnum.id ],
        [ "Familia display", familia.id ],
        [ "Genus display", genus.id ],
        [ "Species display", species.id ],
        [ "Varietas display", varietas.id ],
        [ "[unranked] display", unranked.id ],
        [ "[infraspecies] display", infraspecies.id ]
      ]))
    end
  end
end
