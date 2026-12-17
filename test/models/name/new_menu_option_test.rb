# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"
require "minitest/mock"

# NSL-6078: the New > Name menu offers only the name categories the dataset
# has enabled (name_category.enabled).
class NameNewMenuOptionTest < ActiveSupport::TestCase
  ALL_SLUGS = %w[
    scientific scientific-family-or-above phrase
    named-hybrid hybrid-formula hybrid-formula-unknown-2nd-parent
    cultivar-hybrid cultivar
    other
  ].freeze

  def disable(*codes)
    NameCategory.where(rdf_id: codes).update_all(enabled: false)
  end

  test "offers every item in menu order when every category is enabled" do
    assert_equal ALL_SLUGS, Name::NewMenuOption.available.map(&:slug)
  end

  test "disabled categories leave out their items" do
    disable("cultivar", "cultivar-hybrid")
    assert_equal ALL_SLUGS - %w[cultivar-hybrid cultivar],
                 Name::NewMenuOption.available.map(&:slug)
  end

  test "disabling scientific leaves out both scientific items" do
    disable("scientific")
    slugs = Name::NewMenuOption.available.map(&:slug)
    assert_not_includes slugs, "scientific"
    assert_not_includes slugs, "scientific-family-or-above"
  end

  test "find_available accepts spaces or hyphens" do
    assert_equal "hybrid-formula", Name::NewMenuOption.find_available("hybrid formula").slug
    assert_equal "hybrid-formula", Name::NewMenuOption.find_available("hybrid-formula").slug
  end

  test "find_available returns nil for a disabled item" do
    disable("cultivar")
    assert_nil Name::NewMenuOption.find_available("cultivar")
    assert_not_nil Name::NewMenuOption.find_available("cultivar-hybrid")
  end

  test "category_available? follows name_category.enabled" do
    assert Name::NewMenuOption.category_available?(NameCategory::CULTIVAR_CATEGORY)
    disable("cultivar")
    assert_not Name::NewMenuOption.category_available?(NameCategory::CULTIVAR_CATEGORY)
  end

  test "available_for gives name editors every item" do
    ability = Ability.new(SessionUser.new(groups: [ "edit" ]))
    assert_equal ALL_SLUGS, Name::NewMenuOption.available_for(ability).map(&:slug)
  end

  test "available_for gives common-name editors only other names" do
    ability = Object.new
    def ability.can?(action, _subject) = action == :create_common_name
    assert_equal [ "other" ], Name::NewMenuOption.available_for(ability).map(&:slug)
  end

  test "available_for gives readers nothing" do
    ability = Object.new
    def ability.can?(*) = false
    assert_empty Name::NewMenuOption.available_for(ability)
  end

  test "NameCategory.enabled treats every category as enabled without the column" do
    NameCategory.stub(:column_names, NameCategory.column_names - [ "enabled" ]) do
      disable("cultivar")
      assert_equal NameCategory.count, NameCategory.enabled.count
    end
  end

  test "each item builds a name in its own category" do
    Name::NewMenuOption::OPTIONS.each do |option|
      assert_equal option.category, option.build.name_category.code, option.slug
    end
  end

  test "matches categories on rdf_id when name is a display label" do
    assert_equal "Scientific name", name_categories(:scientific).name
    assert_includes Name::NewMenuOption.available.map(&:slug), "scientific"
  end

  test "falls back to name as a slug when rdf_id is blank" do
    name_categories(:scientific_hybrid_formula)
      .update_columns(name: "scientific hybrid formula", rdf_id: nil)
    assert_includes Name::NewMenuOption.available.map(&:slug), "hybrid-formula"
  end

  test "family or above starts at family rank" do
    name = Name::NewMenuOption.find_available("scientific-family-or-above").build
    assert_equal NameRank.family, name.name_rank
  end
end
