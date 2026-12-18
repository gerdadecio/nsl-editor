# frozen_string_literal: true

#   Copyright 2015 Australian National Botanic Gardens
#
#   This file is part of the NSL Editor.
#
#   Licensed under the Apache License, Version 2.0 (the "License");
#   you may not use this file except in compliance with the License.
#   You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
#   Unless required by applicable law or agreed to in writing, software
#   distributed under the License is distributed on an "AS IS" BASIS,
#   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#   See the License for the specific language governing permissions and
#   limitations under the License.
#
# Loader Name entity
class Loader::Name < ApplicationRecord
  include PreferredMatch
  include SortKeyBulkChanges
  include SortKey
  include SeqCalculator
  include SiblingSynonyms
  include SourcedSynonyms
  include FlippedSynonym
  include InBatchNote
  include InBatchCompilerNote
  include HeadingRecord
  include Partials
  include Doubt
  include SeqGapMaker
  include ReviewComments
  include Voting
  include ReviewCommentContext
  include ForceDelete

  attr_accessor :add_sibling_synonyms
  attr_accessor :add_sourced_synonyms

  strip_attributes
  self.table_name = "loader_name"
  self.primary_key = "id"
  self.sequence_name = "nsl_global_seq"

  # NSL-6039: order the names that match a loader name chronologically, by
  # the earliest publication date of their primary instances' references.
  # iso_publication_date is text (YYYY, YYYY-MM or YYYY-MM-DD). More specific
  # dates sort first, so a missing month or day is padded with 99: 1850
  # sorts as 1850-99-99, after 1850-03 (1850-03-99), which sorts after
  # 1850-03-15. Names without a dated primary reference go last, and names
  # with the same date keep the former simple_name, name.id order.
  MATCH_ORDER = Arel.sql(<<~SQL.squish)
    (select min(rpad(ref.iso_publication_date, 10, '-99-99'))
       from instance pi
       join instance_type pit on pi.instance_type_id = pit.id
       join reference ref on pi.reference_id = ref.id
      where pi.name_id = name.id
        and pit.primary_instance) nulls last,
    name.simple_name,
    name.id
  SQL

  def self.for_batch(batch_id)
    if batch_id.nil? || batch_id == -1
      where("1=1")
    else
      where("loader_batch_id = ?", batch_id)
    end
  end

  scope :avoids_id, ->(avoid_id) { where.not(loader_name: { id: avoid_id }) }

  # NSL-5567: the name records, in any batch, for the name of an instance
  # about to be added to a batch, so the Loader tabs can warn before adding
  # it again. Matches on simple name (indexed by lower(simple_name),
  # loader_batch_id), plus any loaded from the instance itself.
  NAME_RECORD_TYPES = %w[accepted excluded synonym misapplied].freeze
  def self.already_in_batches_for(instance)
    where("lower(loader_name.simple_name) = lower(?)", instance.name.simple_name)
      .or(where(loaded_from_instance_id: instance.id))
      .where(record_type: NAME_RECORD_TYPES)
      .joins(:loader_batch)
      .preload(:loader_batch, :parent)
      .order("loader_batch.name, loader_name.id")
  end

  validates :record_type, presence: true
  validate :validate_family_record
  validates :rank, presence: true
  validates :family, presence: true
  validates :simple_name, presence: true
  validates :simple_name_as_loaded, presence: true
  validates :full_name, presence: true
  validate :validate_distribution
  validate :parent_must_be_accepted_or_excluded

  belongs_to :loader_batch, class_name: "Loader::Batch", foreign_key: "loader_batch_id"
  alias_method :batch, :loader_batch

  has_many :name_review_comments, class_name: "Loader::Name::Review::Comment", foreign_key: "loader_name_id"
  alias_method :review_comments, :name_review_comments

  has_many :children,
    class_name: "Loader::Name",
    foreign_key: "parent_id",
    dependent: :restrict_with_exception

  belongs_to :parent,
    class_name: "Loader::Name",
    foreign_key: "parent_id",
    optional: true

  has_many :loader_name_matches, class_name: "Loader::Name::Match", foreign_key: "loader_name_id"
  alias_method :preferred_matches, :loader_name_matches

  has_many :name_review_votes, class_name: "Loader::Name::Review::Vote", foreign_key: "loader_name_id"
  alias_method :votes, :name_review_votes

  attr_accessor :give_me_focus, :message

  # before_create :set_defaults # rails 6 this was not being called before the validations
  before_validation :set_in_batch_note_defaults, :set_in_batch_compiler_note_defaults
  before_save :compress_whitespace, :consider_sort_key

  before_save :set_children_to_new_batch_id, if: :will_save_change_to_loader_batch_id?

  def set_children_to_new_batch_id
    children.each do |child|
      child.loader_batch_id = loader_batch_id
      # Have to set sort_key here - the default callback to set it fails
      # because at that point in processing the parent's sort_key is empty
      child.sort_key = if child.record_type == "synonym"
        synonym_sort_key(sort_key, child.synonym_type)
      elsif child.record_type == "misapplied"
        misapp_sort_key(sort_key)
      else
        "unknown record type: #{child.record_type}"
      end
      child.save!
    end
  end

  def fresh?
    created_at > 1.hour.ago
  end

  def display_as
    "Loader Name"
  end

  def has_parent?
    parent_id.present?
  end

  def update_if_changed(params, username)
    # strip_attributes is in place and should make this unnecessary
    # but it's not working in the way I expect
    params.keys.each { |key| params[key] = nil if params[key] == "" }
    assign_attributes(params)
    if changed?
      self.updated_by = username
      save!
      "Updated"
    else
      "No change"
    end
  end

  def compress_whitespace
    simple_name.squish!
    full_name.squish!
  end

  def name_match_no_primary?
    false
  end

  def orth_var?
    return false if name_status.blank?

    name_status.downcase.match(/\Aorth/)
  end

  def no_further_processing?
    no_further_processing == true || parent&.no_further_processing == true
  end

  def brief_inspect
    "id: #{id}; simple_name: #{simple_name}"
  end

  def child?
    parent_id.present?
  end

  def self.record_to_flush_results
    r = OpenStruct.new
    r.record_type = "accepted"
    r.id = -1
    r.flushing = true
    r
  end

  def names_simple_or_full_name_matching
    ::Name.where([
      "simple_name = ? or full_name = ?",
      simple_name,
      simple_name
    ])
      .where(duplicate_of_id: nil)
      .joins(:name_type).where(name_type: { scientific: true })
      .order("simple_name, name.id")
  end

  def names_simple_or_full_name_matching_allow_for_ms
    ::Name.where([
      "simple_name = ? or full_name = ? or simple_name = ? or full_name = ?",
      simple_name,
      simple_name,
      simple_name + " MS",
      simple_name + " MS"
    ])
      .where(duplicate_of_id: nil)
      .not_soft_deleted
      .joins(:name_type).where(name_type: { scientific: true })
      .order(MATCH_ORDER)
  end

  # Tried this - much slower, not sure why given Name is set up for lower(f_unaccent()) searches
  def names_unaccent_simple_name_matching
    ::Name.where(
      [ "lower(f_unaccent(simple_name)) = lower(f_unaccent(?))", simple_name ],
    )
      .where(duplicate_of_id: nil)
      .joins(:name_type).where(name_type: { scientific: true })
      .order("simple_name, name.id")
  end

  def matches(type: :strict)
    if type == :strict
      # names_simple_or_full_name_matching
      # names_unaccent_simple_name_matching # 20 x slower
      names_simple_or_full_name_matching_allow_for_ms
    elsif type == :cultivar
      matches_tweaked_for_cultivar
    elsif type == :phrase
      matches_tweaked_for_phrase_name
    else
      throw("Unknown type of matches requested: #{type}'")
    end
  end

  def accepted?
    record_type == "accepted"
  end
  alias_method :standalone?, :accepted?

  def synonym?
    record_type == "synonym"
  end

  def partly?
    publ_partly == "p.p." ||
      partly == "p.p." ||
      synonym_type&.match(/pro parte/)
  end

  def misapplied?
    record_type == "misapplied"
  end
  alias_method :misapp?, :misapplied?

  def heading?
    record_type == "heading"
  end

  # Bulk review voting is only offered from a heading of rank family.
  def family_heading?
    heading? && rank.to_s.downcase == "family"
  end

  def excluded?
    record_type == "excluded"
  end

  def likely_phrase_name?
    simple_name =~ /Herbarium/ || simple_name =~ /sp\./ || simple_name =~ /[0-9][0-9][0-9]/
  end

  # Simple name match, but ignoring herbarium string and parentheses
  # Also, no requirement for scientific name type
  def matches_tweaked_for_phrase_name
    ::Name.where([
      "regexp_replace(simple_name,'[)(]','','g') = regexp_replace(regexp_replace(?,' [A-z][A-z]* Herbarium','','i'),'[)(]','','g')", simple_name
    ])
      .where(duplicate_of_id: nil)
      .not_soft_deleted
      .order(MATCH_ORDER)
  end

  def likely_cultivar?
    simple_name =~ /'/
  end

  # No requirement for scientific name type
  def matches_tweaked_for_cultivar
    ::Name.where(simple_name: simple_name)
      .where(duplicate_of_id: nil)
      .not_soft_deleted
      .order(MATCH_ORDER)
  end

  def synonym_without_synonym_type?
    synonym? & synonym_type.blank?
  end

  # r relationship
  # i instance
  # t type
  # i id
  def riti
    return if accepted?
    return if excluded?

    return InstanceType.find_by_name(synonym_type || "misapplied").id if misapplied?

    if taxonomic?
      return InstanceType.find_by_name("doubtful pro parte taxonomic synonym").id if riti_doubtful? && pp?

      return InstanceType.find_by_name("doubtful taxonomic synonym").id if riti_doubtful?

      return InstanceType.find_by_name("pro parte taxonomic synonym").id if pp?

      InstanceType.find_by_name("taxonomic synonym").id

    elsif nomenclatural?
      return InstanceType.find_by_name("doubtful pro parte nomenclatural synonym").id if riti_doubtful? && pp?

      return InstanceType.find_by_name("doubtful nomenclatural synonym").id if riti_doubtful?

      return InstanceType.find_by_name("pro parte nomenclatural synonym").id if pp?

      InstanceType.find_by_name("nomenclatural synonym").id

    elsif InstanceType.where(name: synonym_type).size == 1
      InstanceType.find_by_name(synonym_type).id
    elsif synonym_type.blank?
      raise "The loader-name is a synonym with no synonym type - please set a synonym type in 'Edit Raw' then try again."
    else
      raise "That synonym type is not recognised -- try another one if possible."
    end
  end

  def taxonomic?
    synonym_type == "taxonomic synonym"
  end

  def nomenclatural?
    synonym_type == "nomenclatural synonym"
  end

  def pp?
    partly == "p.p."
  end

  # This is different to the default name search
  def self.bulk_operations_search(name_string)
    ns = name_string.downcase.tr("*", "%")
    Loader::Name.where([
      Constants::BULK_OPERATIONS_WHERE_FRAG,
      ns,
      ns,
      ns,
      ns,
      ns,
      ns
    ])
  end

  def self.simple_name_search(name_string)
    bulk_operations_search(name_string)
  end

  # This is used in bulk jobs
  def self.family_string_search(family_string)
    fam = family_string.downcase.tr("*", "%")
    Loader::Name.where([ "lower(family) like lower(?) ", fam ])
  end

  # This is used in bulk jobs
  def self.acc_string_search(acc_string)
    name = acc_string.downcase.tr("*", "%")
    Loader::Name.where([
      "(record_type = 'accepted' and lower(simple_name) like lower(?))  or
                        (exists (select null from loader_name parent
                                  where parent.id = loader_name.parent_id
                                    and parent.record_type = 'accepted'
                                    and lower(parent.simple_name) like lower(?)))",
      name,
      name
    ])
  end

  # This is used in bulk jobs
  def self.exc_string_search(exc_string)
    name = exc_string.downcase.tr("*", "%")
    Loader::Name.where([
      "(record_type = 'excluded' and lower(simple_name) like lower(?))  or
                        (exists (select null from loader_name parent
                                  where parent.id = loader_name.parent_id
                                    and parent.record_type = 'excluded'
                                    and lower(parent.simple_name) like lower(?)))",
      name,
      name
    ])
  end

  def self.accepted_or_excluded_search
    Loader::Name.where("record_type in ('accepted','excluded')")
  end

  def self.create(params, username)
    loader_name = Loader::Name.new(params)
    loader_name.seq = calc_seq(params) if consider_seq(params)
    loader_name.created_manually = true
    if loader_name.loader_batch_id.blank?
      loader_name.loader_batch_id = find(params[:parent_id])
        .loader_batch_id
    end
    loader_name.doubtful = false
    raise loader_name.errors.full_messages.first.to_s unless loader_name.save_with_username(username)

    loader_name
  end

  def save_with_username(username)
    self.created_by = self.updated_by = username
    set_defaults
    save
  end

  def set_defaults
    self.simple_name_as_loaded = simple_name
  end

  def ok_to_delete?
    children.empty? && loader_name_matches.empty?
  end

  def new_child(base_seq = seq)
    loader_name = Loader::Name.new
    loader_name.parent_id = id
    loader_name.simple_name = loader_name.full_name = nil
    loader_name.family = family
    loader_name.loader_batch_id = loader_batch_id
    loader_name.seq = base_seq + 1
    loader_name.created_manually = true
    loader_name
  end

  def new_synonym(base_seq: seq)
    loader_name = new_child(base_seq)
    loader_name.record_type = "synonym"
    if sort_key.present?
      loader_name.sort_key = sort_key + ".a-synonym." + "user-to-complete"
    end
    loader_name
  end

  def new_misapp(base_seq: seq)
    loader_name = new_child(base_seq)
    loader_name.record_type = "misapplied"
    if sort_key.present?
      loader_name.sort_key = sort_key + ".b-misapp." + "user-to-complete"
    end
    loader_name
  end

  def preferred_match?
    preferred_matches.size > 0
  end

  def preferred_match
    return unless preferred_match?

    throw("more than one preferred match") unless preferred_matches.size == 1
    preferred_matches.first
  end

  def self.create_instance_for(taxon_s, authorising_user, search)
    records = errors = 0
    @ref = Reference.find(REF_ID)
    search.order(:seq).each do |match|
      creator = match.instance_creator_for_preferred_matches(authorising_user)
      creator.create
      records += creator.created || 0
      errors += creator.errors || 0
    end
    entry = "Job finished: create instance for preferred matches for '#{taxon_s}', #{authorising_user}; records created: #{records}; errors: #{errors}"
    BulkProcessingLog.log(entry, "job controller")
    [ records, errors ]
  end

  def match_for_name_id(name_id)
    loader_name_matches.where(name_id: name_id)
  end

  def misapp_html
    return unless misapp?
    return unless original_text.present?

    Rails::Html::FullSanitizer.new.sanitize(original_text)
  end

  def validate_family_record
    return if rank.blank?
    return unless rank.downcase == "family"

    return if family == simple_name
    return if family == full_name

    errors.add(:family, "must match simple name or full name for a family")
  end

  def validate_distribution
    return unless accepted?

    dv = DistributionValidator.new(
      distribution,
      DistRegion.all
                .order(:sort_order)
                .collect(&:name),
    )
    return if dv.validate

    errors.add(:distribution, dv.error)
  end

  def parent_must_be_accepted_or_excluded
    return if parent.blank?
    return if parent.accepted?
    return if parent.excluded?

    errors.add(:parent_id, "Must be accepted or excluded")
  end
end
