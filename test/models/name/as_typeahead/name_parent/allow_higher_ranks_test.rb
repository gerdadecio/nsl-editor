# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#   This file is part of the NSL Editor.
#   Licensed under the Apache License, Version 2.0

require "test_helper"
require "models/name/as_typeahead/name_parent/name_parent_test_helper"

# The phrase name form's "Show higher ranks" box sends allow_higher_ranks=1,
# which replaces the parent rank restrictions with "any rank above the
# name's rank". Each case searches for one fixture name, so the 50-row
# limit can't hide a result.
class NameParentAllowHigherRanksTest < ActiveSupport::TestCase
  def setup
    set_name_parent_rank_restrictions_on
  end

  def offered_to_a_species?(name, allow_higher_ranks)
    Name::AsTypeahead::ForParent.new(
      term: name.full_name,
      avoid_id: -1,
      rank_id: NameRank.species.id,
      allow_higher_ranks: allow_higher_ranks
    ).suggestions.pluck(:id).include?(name.id)
  end

  test "a family is not offered to a species when the box is not ticked" do
    assert_not offered_to_a_species?(names(:a_family), "0")
  end

  test "a family is offered to a species when the box is ticked" do
    assert offered_to_a_species?(names(:a_family), "1")
  end

  test "a genus is still offered to a species when the box is ticked" do
    assert offered_to_a_species?(names(:a_genus), "1")
  end

  test "a name of the same rank is not offered when the box is ticked" do
    assert_not offered_to_a_species?(names(:a_species), "1")
  end

  test "a name of a lower rank is not offered when the box is ticked" do
    assert_not offered_to_a_species?(names(:a_subspecies), "1")
  end
end
