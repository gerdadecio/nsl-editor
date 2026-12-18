# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6078: category_for_edit finds the category by code and caches it.
class NameCategoryForEditTest < ActiveSupport::TestCase
  setup do
    @name = names(:a_cultivar)
  end

  test "is the name's own category" do
    assert_equal names(:a_cultivar).name_type.name_category, @name.category_for_edit
  end

  test "does not query again for the same category" do
    @name.category_for_edit
    assert_no_queries { @name.category_for_edit }
  end

  test "follows change_category_name_to after the first lookup" do
    assert @name.category_for_edit.cultivar?
    @name.change_category_name_to = NameCategory::CULTIVAR_HYBRID_CATEGORY
    assert @name.category_for_edit.cultivar_hybrid?
  end
end
