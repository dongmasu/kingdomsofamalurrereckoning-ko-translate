#!/usr/bin/env ruby

require 'csv'
require 'digest'
require 'json'
require 'fileutils'
require 'open3'
require_relative 'build-proper-name-inventory'
require_relative 'proper-name-cell-editor'

module AsterSpellingD22002
  extend self

  ROOT = File.expand_path('../../..', __dir__)
  AUDIT = __dir__
  INDEX = File.join(ROOT, 'work/zh_cn/translation-reference/glossary/proper-name-occurrences.tsv')
  LEDGER = File.join(AUDIT, 'dialogue-context-review-ledger.tsv')
  MANIFEST = File.join(AUDIT, 'proper-name-edits-D22002.tsv')
  FINGERPRINT_MANIFEST = File.join(AUDIT, 'dialogue-context-fingerprint-updates-D22002.tsv')
  BACKUP = '/private/tmp/ko-translate-backups/20261208/before-aster-D22002'
  LEGACY = /아스터|아스테르/
  ENGLISH_ASTER = /(?<![A-Za-z0-9])Aster(?![A-Za-z0-9])/i
  EXPECTED_KEYS = {
    'base' => %w[502 609 1284 1620 2083 3241 3770 4018 4093 4349 4419],
    'default' => %w[
      3327 9305 12293 12488 13184 16231 19925 21252 21660 21981 22392 24772
      25720 26551 26805 27375 29296 29348 29939 33141 33266 34152 39331 39557
      40136 43887 45816 46517 48979 49259 50130 50239 51990 56816 57074 61845
      63528
    ]
  }.freeze
  EXPECTED_EDITS = { 'base' => 3, 'default' => 20 }.freeze
  EXPECTED_EDIT_IDS = {
    'base' => %w[502 609 1620],
    'default' => %w[
      3327 12293 12488 16231 21252 21981 22392 27375 39331 39557 40136 43887
      46517 49259 50130 50239 51990 56816 57074 63528
    ]
  }.freeze
  EXPECTED_OCCURRENCE_SNAPSHOTS = 20
  DECISION = 'D-22002: The user selected 애스터 as the consistent Korean spelling for the exact English name Aster. This is an orthographic decision only; it does not assert that every Aster compound has the same referent or ownership.'

  def inventory
    %w[base default].to_h do |resource|
      rows = build_inventory(
        resource,
        *%w[en_us ja_jp zh_cn work].map do |locale|
          read_rows(inventory_paths(ROOT, locale, resource))
        end
      )
      [resource, rows]
    end
  end

  def reviewed_rows
    inventory.flat_map do |resource, rows|
      aster_rows = rows.select do |row|
        JSON.parse(row.fetch(3)).any? { |text| text.to_s.match?(ENGLISH_ASTER) }
      end
      actual_ids = aster_rows.map { |row| row.fetch(1) }
      expected_ids = EXPECTED_KEYS.fetch(resource)
      raise "#{resource} Aster source scope changed: #{actual_ids.inspect}" unless
        actual_ids == expected_ids

      aster_rows.map do |row|
        english = JSON.parse(row.fetch(3)).join("\n")
        japanese = JSON.parse(row.fetch(4)).join("\n")
        chinese = row.fetch(5)
        korean = row.fetch(6)
        raise "missing aligned source evidence at #{resource}:#{row[1]}" if
          japanese.empty? || chinese.empty?

        updated = korean.gsub(LEGACY, '애스터')
        {
          'resource' => resource,
          'ID_Linha' => row.fetch(1),
          'Tipo_Variante' => row.fetch(2),
          'entity_key' => 'name:aster-spelling',
          'status' => 'accepted',
          'old' => korean,
          'new' => updated,
          'evidence' => DECISION,
          'english' => english,
          'japanese' => japanese,
          'chinese' => chinese
        }
      end
    end
  end

  def edits
    reviewed_rows.select { |row| row.fetch('old') != row.fetch('new') }
  end

  def read_plan(rows)
    if File.file?(MANIFEST)
      bytes = File.binread(MANIFEST)
      records = tsv_records(bytes)
      headers = record_values(bytes, records.fetch(0))
      data = records.drop(1).map do |record|
        headers.zip(record_values(bytes, record)).to_h
      end
    else
      data = rows.select { |row| row.fetch('old') != row.fetch('new') }
    end

    actual_keys = data.map { |row| [row.fetch('resource'), row.fetch('ID_Linha')] }
    expected_keys = EXPECTED_EDIT_IDS.flat_map do |resource, ids|
      ids.map { |id| [resource, id] }
    end
    raise 'Aster edit plan has duplicate keys' unless actual_keys.uniq == actual_keys
    raise 'Aster edit plan scope changed' unless actual_keys.sort == expected_keys.sort
    counts = data.group_by { |row| row.fetch('resource') }.transform_values(&:length)
    raise "Aster edit plan counts changed: #{counts.inspect}" unless counts == EXPECTED_EDITS

    inventory_by_key = rows.to_h do |row|
      [[row.fetch('resource'), row.fetch('ID_Linha')], row]
    end
    data.each do |edit|
      key = [edit.fetch('resource'), edit.fetch('ID_Linha')]
      current = inventory_by_key.fetch(key)
      raise "edit plan source changed at #{key.inspect}" unless
        edit.fetch('english') == current.fetch('english') &&
        edit.fetch('japanese') == current.fetch('japanese') &&
        edit.fetch('chinese') == current.fetch('chinese')
      raise "edit plan old/new mismatch at #{key.inspect}" unless
        edit.fetch('old').match?(LEGACY) &&
        edit.fetch('old').gsub(LEGACY, '애스터') == edit.fetch('new')
      raise "unexpected active value at #{key.inspect}" unless
        current.fetch('old') == edit.fetch('old') ||
        current.fetch('old') == edit.fetch('new')
    end
    data
  end

  def tsv_records(bytes)
    records = []
    fields = []
    start = 0
    field_start = 0
    quoted = false
    index = 0
    while index < bytes.bytesize
      byte = bytes.getbyte(index)
      if byte == 34
        if quoted && bytes.getbyte(index + 1) == 34
          index += 2
          next
        end
        quoted = !quoted
      elsif !quoted && byte == 9
        fields << (field_start...index)
        field_start = index + 1
      elsif !quoted && byte == 10
        finish = index > 0 && bytes.getbyte(index - 1) == 13 ? index - 1 : index
        fields << (field_start...finish)
        records << { start: start, finish: index + 1, fields: fields }
        fields = []
        start = index + 1
        field_start = index + 1
      end
      index += 1
    end
    raise 'unclosed quote in TSV' if quoted
    if start < bytes.bytesize || !fields.empty?
      fields << (field_start...bytes.bytesize)
      records << { start: start, finish: bytes.bytesize, fields: fields }
    end
    records
  end

  def decode_field(bytes, span)
    value = bytes.byteslice(span).dup.force_encoding('UTF-8')
    return value unless value.start_with?('"')
    raise 'malformed quoted TSV field' unless value.end_with?('"')

    value[1...-1].gsub('""', '"')
  end

  def record_values(bytes, record)
    record.fetch(:fields).map { |span| decode_field(bytes, span) }
  end

  def encode_field(value)
    %("#{value.to_s.gsub('"', '""')}")
  end

  def update_occurrence_snapshots(bytes, target_edits)
    records = tsv_records(bytes)
    headers = record_values(bytes, records.fetch(0))
    columns = headers.each_with_index.to_h
    resource_column = columns.fetch('resource')
    id_column = columns.fetch('ID_Linha')
    korean_column = columns.fetch('korean_current')
    changes = []
    rows_by_id = Hash.new(0)

    records.drop(1).each do |record|
      values = record_values(bytes, record)
      next unless values.fetch(resource_column) == 'default'
      edit = target_edits[values.fetch(id_column)]
      next unless edit
      raise "stale occurrence snapshot at default:#{edit['ID_Linha']}" unless
        values.fetch(korean_column) == edit.fetch('old')

      span = record.fetch(:fields).fetch(korean_column)
      changes << [span, encode_field(edit.fetch('new')).b]
      rows_by_id[edit.fetch('ID_Linha')] += 1
    end
    raise "unexpected occurrence snapshot count #{changes.length}" unless
      changes.length == EXPECTED_OCCURRENCE_SNAPSHOTS

    updated = bytes.dup
    changes.sort_by { |span, _replacement| -span.begin }.each do |span, replacement|
      updated[span] = replacement
    end
    [updated, rows_by_id]
  end

  def validate_occurrence_snapshots(bytes, target_edits)
    records = tsv_records(bytes)
    headers = record_values(bytes, records.fetch(0))
    columns = headers.each_with_index.to_h
    rows_by_id = Hash.new(0)
    records.drop(1).each do |record|
      values = record_values(bytes, record)
      next unless values.fetch(columns.fetch('resource')) == 'default'
      id = values.fetch(columns.fetch('ID_Linha'))
      edit = target_edits[id]
      next unless edit
      raise "stale occurrence snapshot at default:#{id}" unless
        values.fetch(columns.fetch('korean_current')) == edit.fetch('new')

      rows_by_id[id] += 1
    end
    raise "unexpected occurrence snapshot total #{rows_by_id.values.sum}" unless
      rows_by_id.values.sum == EXPECTED_OCCURRENCE_SNAPSHOTS
    rows_by_id
  end

  def update_fingerprints(bytes, source_rows, target_edits)
    lines = bytes.lines
    raise 'empty dialogue-context ledger' if lines.empty?
    headers = lines.first.delete_suffix("\n").delete_suffix("\r").split("\t", -1)
    id_column = headers.index('id')
    resource_column = headers.index('resource')
    fingerprint_column = headers.index('source_fingerprint')
    raise 'unexpected dialogue-context ledger header' unless
      id_column && resource_column && fingerprint_column

    patches = []
    manifest = []
    seen = []
    offset = lines.first.bytesize
    lines.drop(1).each do |line|
      eol_size = line.end_with?("\r\n") ? 2 : (line.end_with?("\n") ? 1 : 0)
      body = line.byteslice(0, line.bytesize - eol_size)
      fields = body.split("\t", -1)
      if fields[resource_column] == 'default' && target_edits.key?(fields[id_column])
        id = fields[id_column]
        raise "duplicate dialogue-context ledger ID #{id}" if seen.include?(id)
        seen << id
        source = source_rows.fetch(id)
        en = JSON.parse(source.fetch(3)).join("\n")
        ja = JSON.parse(source.fetch(4)).join("\n")
        zh = source.fetch(5)
        ko = target_edits.fetch(id).fetch('new')
        expected = Digest::SHA256.hexdigest([en, ja, zh, ko].join("\0"))
        old = fields.fetch(fingerprint_column)
        position = body.rindex(old)
        raise "missing fingerprint field at default:#{id}" unless position
        patches << [(offset + position)...(offset + position + old.bytesize), expected.b]
        manifest << ['default', id, old, expected]
      end
      offset += line.bytesize
    end
    raise "ledger coverage mismatch: #{seen.sort_by(&:to_i).inspect}" unless
      seen.sort_by(&:to_i) == target_edits.keys.sort_by(&:to_i)

    updated = bytes.dup
    patches.sort_by { |span, _replacement| -span.begin }.each do |span, replacement|
      updated[span] = replacement
    end
    [updated, manifest]
  end

  def csv_manifest(rows)
    headers = %w[
      resource ID_Linha Tipo_Variante entity_key status old new evidence
      english japanese chinese
    ]
    CSV.generate(col_sep: "\t", row_sep: "\r\n", force_quotes: true) do |csv|
      csv << headers
      rows.each { |row| csv << headers.map { |header| row.fetch(header) } }
    end
  end

  def apply_default_edits(rows)
    path = File.join(ROOT, 'work/zh_cn/locatexts_zh_cn.koalocatext_default.csv')
    backup = File.join(BACKUP, File.basename(path))
    original = File.binread(path)
    FileUtils.mkdir_p(File.dirname(backup))
    if File.exist?(backup)
      raise "default backup differs: #{backup}" unless File.binread(backup) == original
    else
      File.binwrite(backup, original)
    end
    raise 'default backup mismatch' unless File.binread(backup) == original

    tool = File.join(ROOT, 'tools/replace_text_preserve_eol.py')
    rows.each do |edit|
      output, status = Open3.capture2e(
        'python3', tool, path,
        '--id', edit.fetch('ID_Linha'),
        '--old', edit.fetch('old'),
        '--new', edit.fetch('new')
      )
      raise "guarded default edit failed at #{edit.fetch('ID_Linha')}: #{output}" unless
        status.success?
    end
  end

  def fingerprint_manifest(rows)
    CSV.generate(col_sep: "\t", row_sep: "\r\n", force_quotes: true) do |csv|
      csv << %w[resource id old_source_fingerprint new_source_fingerprint]
      rows.each { |row| csv << row }
    end
  end

  def write_guarded(path, before, after, backup)
    return if before == after
    FileUtils.mkdir_p(File.dirname(backup))
    if File.exist?(backup)
      raise "backup differs: #{backup}" unless File.binread(backup) == before
    else
      File.binwrite(backup, before)
    end
    raise "backup mismatch: #{backup}" unless File.binread(backup) == before
    raise "active file changed: #{path}" unless File.binread(path) == before
    temporary = "#{path}.tmp-#{Process.pid}"
    File.binwrite(temporary, after)
    File.rename(temporary, path)
    raise "write verification failed: #{path}" unless File.binread(path) == after
  end

  def run(mode)
    raise 'use --check or --apply' unless %w[--check --apply].include?(mode)
    rows = reviewed_rows
    plan = read_plan(rows)
    current_by_key = rows.to_h do |row|
      [[row.fetch('resource'), row.fetch('ID_Linha')], row.fetch('old')]
    end
    pending = plan.select do |edit|
      current_by_key.fetch([edit.fetch('resource'), edit.fetch('ID_Linha')]) == edit.fetch('old')
    end
    complete = plan.select do |edit|
      current_by_key.fetch([edit.fetch('resource'), edit.fetch('ID_Linha')]) == edit.fetch('new')
    end
    raise 'Aster plan has an unexpected pending/complete split' unless
      pending.length + complete.length == plan.length
    raise 'Aster source inventory must contain 48 rows' unless rows.length == 48
    targets = plan.select { |row| row.fetch('resource') == 'default' }
      .to_h { |row| [row.fetch('ID_Linha'), row] }
    snapshot_counts = validate_occurrence_snapshots(File.binread(INDEX), targets)
    if mode == '--check'
      puts "CHECK PASS: 48 exact English Aster rows; #{plan.length} approved edits; " \
        "#{pending.length} pending and #{complete.length} applied; " \
        "#{snapshot_counts.values.sum} linked snapshots current."
      return
    end
    raise 'all Aster edits are already applied' if pending.empty?
    raise "fingerprint manifest already exists: #{FINGERPRINT_MANIFEST}" if
      File.exist?(FINGERPRINT_MANIFEST)

    source_default = inventory.fetch('default').to_h { |row| [row.fetch(1), row] }
    index_before = File.binread(INDEX)
    ledger_before = File.binread(LEDGER)
    index_after, updated_snapshot_counts = update_occurrence_snapshots(index_before, targets)
    ledger_after, fingerprints = update_fingerprints(ledger_before, source_default, targets)
    raise 'fingerprint update count mismatch' unless fingerprints.length == targets.length

    unless File.file?(MANIFEST)
      File.binwrite(MANIFEST, csv_manifest(plan))
    end
    pending_base = pending.select { |row| row.fetch('resource') == 'base' }
    unless pending_base.empty?
      base_manifest = File.join('/private/tmp', "aster-D22002-base-#{Process.pid}.tsv")
      File.binwrite(base_manifest, csv_manifest(pending_base))
      base_path = File.join(ROOT, 'work/zh_cn/locatexts_zh_cn.koalocatext_base.csv')
      checks = ProperNameCellEditor.apply(
        ROOT, base_manifest, BACKUP,
        'base' => Digest::SHA256.file(base_path).hexdigest
      )
      raise 'base editor did not update its pending cells' unless
        checks.sum { |check| check.fetch(:cells) } == pending_base.length
    end
    pending_default = pending.select { |row| row.fetch('resource') == 'default' }
    apply_default_edits(pending_default) unless pending_default.empty?

    final_inventory = inventory
    plan.each do |edit|
      active = final_inventory.fetch(edit.fetch('resource')).find do |row|
        row.fetch(1) == edit.fetch('ID_Linha')
      end
      raise "post-edit mismatch at #{edit['resource']}:#{edit['ID_Linha']}" unless
        active.fetch(6) == edit.fetch('new')
    end
    write_guarded(INDEX, index_before, index_after, File.join(BACKUP, File.basename(INDEX)))
    write_guarded(LEDGER, ledger_before, ledger_after, File.join(BACKUP, File.basename(LEDGER)))
    File.binwrite(FINGERPRINT_MANIFEST, fingerprint_manifest(fingerprints))

    snapshot_total = updated_snapshot_counts.values.sum
    puts "APPLIED: #{pending.length} cells; #{snapshot_total} occurrence snapshots; " \
      "#{fingerprints.length} ledger fingerprints."
  end
end

if $PROGRAM_NAME == __FILE__
  begin
    AsterSpellingD22002.run(ARGV.fetch(0, ''))
  rescue StandardError => error
    warn error.message
    exit 1
  end
end
