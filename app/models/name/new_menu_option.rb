# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0

# The items in the New > Name menu, each mapped to the name_category it
# creates. Several items can share a category: "scientific" has a
# family-or-above variant that only changes the starting rank and the
# type and rank choices on the form.
#
# An item is available when its category exists in this dataset's
# name_category table (matched on NameCategory#code) and is enabled
# (name_category.enabled). A dataset
# turns categories off by setting enabled = false, e.g. cultivar in AFD.
class Name::NewMenuOption
  Option = Data.define(:slug, :label, :category, :group, :factory) do
    def build
      Name::AsNew.public_send(factory)
    end
  end

  OPTIONS = [
    Option.new(slug: "scientific", label: "Scientific name",
               category: NameCategory::SCIENTIFIC_CATEGORY, group: :scientific,
               factory: :scientific),
    Option.new(slug: "scientific-family-or-above", label: "Scientific name family or above",
               category: NameCategory::SCIENTIFIC_CATEGORY, group: :scientific,
               factory: :scientific_family_or_above),
    Option.new(slug: "phrase", label: "Phrase name",
               category: NameCategory::PHRASE_NAME, group: :scientific,
               factory: :phrase),
    Option.new(slug: "named-hybrid", label: "Named Hybrid",
               category: NameCategory::NAMED_HYBRID_CATEGORY, group: :hybrid,
               factory: :named_hybrid),
    Option.new(slug: "hybrid-formula", label: "Hybrid formula name",
               category: NameCategory::SCIENTIFIC_HYBRID_FORMULA_CATEGORY, group: :hybrid,
               factory: :scientific_hybrid),
    Option.new(slug: "hybrid-formula-unknown-2nd-parent", label: "Hybrid formula unknown 2nd parent name",
               category: NameCategory::SCIENTIFIC_HYBRID_FORMULA_UNKNOWN_2ND_PARENT_CATEGORY, group: :hybrid,
               factory: :scientific_hybrid_unknown_2nd_parent),
    Option.new(slug: "cultivar-hybrid", label: "Cultivar hybrid name",
               category: NameCategory::CULTIVAR_HYBRID_CATEGORY, group: :cultivar,
               factory: :cultivar_hybrid),
    Option.new(slug: "cultivar", label: "Cultivar name",
               category: NameCategory::CULTIVAR_CATEGORY, group: :cultivar,
               factory: :cultivar),
    Option.new(slug: "other", label: "Other name",
               category: NameCategory::OTHER_CATEGORY, group: :other,
               factory: :other),
  ].freeze

  def self.enabled_categories
    NameCategory.enabled_codes
  end

  def self.available
    enabled = enabled_categories
    OPTIONS.select { |option| enabled.include?(option.category) }
  end

  # The items a user may see: everything for name editors, only "other"
  # names for common-name editors.
  def self.available_for(ability)
    if ability.can?(:manage, Name)
      available
    elsif ability.can?(:create_common_name, Name)
      available.select { |option| option.category == NameCategory::OTHER_CATEGORY }
    else
      []
    end
  end

  # Slugs arrive with spaces or hyphens ("hybrid formula", "hybrid-formula").
  def self.find_available(slug)
    slug = slug.to_s.tr(" ", "-")
    available.find { |option| option.slug == slug }
  end

  def self.category_available?(category_name)
    enabled_categories.include?(category_name)
  end
end
