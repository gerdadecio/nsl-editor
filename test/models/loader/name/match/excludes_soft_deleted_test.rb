# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0
require "test_helper"

# NSL-6072: a soft-deleted name is never offered as a match for a loader name.
class LoaderNameMatchExcludesSoftDeletedTest < ActiveSupport::TestCase
  SIMPLE_NAME = "Softdeletia matchia"

  setup do
    @loader_name = loader_names(:accepted_one)
    @loader_name.update_columns(simple_name: SIMPLE_NAME)
    @name = names(:angophora_costata)
    @name.update_columns(simple_name: SIMPLE_NAME)
  end

  test "strict matches exclude a soft-deleted name" do
    assert_excluded_once_soft_deleted { @loader_name.matches }
  end

  test "cultivar matches exclude a soft-deleted name" do
    assert_excluded_once_soft_deleted { @loader_name.matches(type: :cultivar) }
  end

  test "phrase name matches exclude a soft-deleted name" do
    assert_excluded_once_soft_deleted { @loader_name.matches(type: :phrase) }
  end

  private

  def assert_excluded_once_soft_deleted
    assert_includes yield.map(&:id), @name.id, "a live name should be offered"
    @name.update_columns(deleted_at: Time.current)
    assert_not_includes yield.map(&:id), @name.id, "a soft-deleted name should not be offered"
  end
end
