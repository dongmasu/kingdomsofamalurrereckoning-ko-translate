#!/usr/bin/env ruby

require 'csv'
require 'digest'
require 'fileutils'
require 'open3'
require 'tempfile'
require_relative 'build-proper-name-inventory'

ROOT = File.expand_path('../../..', __dir__)
AUDIT = __dir__
GLOSSARY = File.join(ROOT, 'work/zh_cn/translation-reference/glossary/proper-name-glossary.tsv')
OCCURRENCES = File.join(ROOT, 'work/zh_cn/translation-reference/glossary/proper-name-occurrences.tsv')
LEDGER = File.join(AUDIT, 'dialogue-context-review-ledger.tsv')
MANIFEST = File.join(AUDIT, 'proper-name-edits-D22001.tsv')
FINGERPRINT_MANIFEST = File.join(AUDIT, 'dialogue-context-fingerprint-updates-D22001.tsv')
BACKUP = '/private/tmp/ko-translate-backups/20261208/before-askel-thorin-D22001'
ENTITY = 'person:askel-thorin'
FULL_IDS = %w[2031 9831 10304 27513 35202 55134 62635].freeze
SHORT_IDS = %w[5142 9429 11156 12269 17870 20545 41420 43285 49840 50811].freeze
ALL_IDS = (FULL_IDS + SHORT_IDS).freeze
DECISION = 'D-22001: English identifies Askel/Askel Thorin; Japanese アスケル supports the name reading and Chinese corroborates identity. The user reports that the in-game pronunciation sounds closer to 애스켈. Use 애스켈 소린(Askel Thorin) or 애스켈(Askel), pairing every source occurrence. This supersedes D-20834 only for the Korean pronunciation; 소린 is retained.'

def table_rows(path)
  read_rows(path)
end

def indexed_rows(path)
  table_rows(path).to_h { |row| [row.fetch('ID_Linha'), row] }
end

def scan_tsv(bytes)
  records = []
  fields = []
  record_start = 0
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
      records << { start: record_start, finish: index + 1, fields: fields }
      fields = []
      record_start = index + 1
      field_start = index + 1
    end
    index += 1
  end
  raise 'unclosed quote in TSV' if quoted
  if record_start < bytes.bytesize || !fields.empty?
    fields << (field_start...bytes.bytesize)
    records << { start: record_start, finish: bytes.bytesize, fields: fields }
  end
  records
end

def decode_field(bytes, span)
  value = bytes.byteslice(span).dup.force_encoding('UTF-8')
  if value.start_with?('"')
    raise 'malformed quoted TSV field' unless value.end_with?('"')
    value[1...-1].gsub('""', '"')
  else
    value
  end
end

def record_values(bytes, record)
  record.fetch(:fields).map { |span| decode_field(bytes, span) }
end

def encode_field(value)
  %("#{value.to_s.gsub('"', '""')}")
end

def apply_fingerprint_updates(bytes, ids, sources, targets)
  lines = bytes.lines
  raise 'empty review ledger' if lines.empty?
  headers = lines.first.delete_suffix("\n").delete_suffix("\r").split("\t", -1)
  id_column = headers.index('id')
  resource_column = headers.index('resource')
  fingerprint_column = headers.index('source_fingerprint')
  raise 'unexpected review ledger header' unless id_column && resource_column && fingerprint_column

  seen = []
  patches = []
  manifest = []
  offset = lines.first.bytesize
  lines.drop(1).each do |line|
    eol_size = line.end_with?("\r\n") ? 2 : (line.end_with?("\n") ? 1 : 0)
    body = line.byteslice(0, line.bytesize - eol_size)
    fields = body.split("\t", -1)
    unless fields[resource_column] == 'default' && ids.include?(fields[id_column])
      offset += line.bytesize
      next
    end
    id = fields[id_column]
    raise "duplicate ledger ID #{id}" if seen.include?(id)
    seen << id
    expected = Digest::SHA256.hexdigest(
      [sources.fetch('en').fetch(id).fetch('Texto'),
       sources.fetch('ja').fetch(id).fetch('Texto'),
       sources.fetch('zh').fetch(id).fetch('Texto'),
       targets.fetch(id)].join("\0")
    )
    old = fields.fetch(fingerprint_column)
    field_start = body.rindex(old)
    raise "missing ledger fingerprint at #{id}" unless field_start
    patches << [(offset + field_start)...(offset + field_start + old.bytesize), old.b, expected.b]
    manifest << ['default', id, old, expected]
    offset += line.bytesize
  end
  raise "ledger coverage mismatch: #{seen.inspect}" unless seen.sort_by(&:to_i) == ids.sort_by(&:to_i)

  updated = bytes.dup
  patches.sort_by { |span, _old, _new| -span.begin }.each do |span, _old, replacement|
    updated[span] = replacement
  end
  [updated, manifest]
end

def render_fingerprint_manifest(rows)
  CSV.generate(col_sep: "\t", row_sep: "\r\n", force_quotes: true) do |csv|
    csv << %w[resource id old_source_fingerprint new_source_fingerprint]
    rows.each { |row| csv << row }
  end
end

def write_new_or_same(path, bytes)
  if File.exist?(path)
    raise "generated file differs: #{path}" unless File.binread(path) == bytes
  else
    File.binwrite(path, bytes)
  end
end

def replace_table_fields(bytes, record, values)
  raise 'field count changed' unless record.fetch(:fields).length == values.length
  patches = record.fetch(:fields).each_with_index.map do |span, index|
    old = bytes.byteslice(span)
    [span, old, encode_field(values.fetch(index)).b]
  end
  updated = bytes.dup
  patches.sort_by { |span, _old, _new| -span.begin }.each do |span, _old, replacement|
    updated[span] = replacement
  end
  updated
end

def write_atomic_with_backup(path, bytes, backup_path)
  FileUtils.mkdir_p(File.dirname(backup_path))
  original = File.binread(path)
  if File.exist?(backup_path)
    raise "backup differs: #{backup_path}" unless File.binread(backup_path) == original
  else
    File.binwrite(backup_path, original)
  end
  raise "backup mismatch: #{backup_path}" unless File.binread(backup_path) == original
  raise "active file changed: #{path}" unless File.binread(path) == original
  temporary = "#{path}.tmp-#{Process.pid}"
  File.binwrite(temporary, bytes)
  File.rename(temporary, path)
  raise "write verification failed: #{path}" unless File.binread(path) == bytes
end

def replace_with_guarded_tool(path, edit)
  tool = File.join(ROOT, 'tools/replace_text_preserve_eol.py')
  output, status = Open3.capture2e(
    'python3', tool, path,
    '--id', edit.fetch('ID_Linha'),
    '--old', edit.fetch('old'),
    '--new', edit.fetch('new')
  )
  raise "guarded CSV edit failed at #{edit.fetch('ID_Linha')}: #{output}" unless status.success?
end

def main
  abort 'Usage: ruby review-askel-thorin-pronunciation-D22001.rb --check|--apply|--refresh-index' unless
    %w[--check --apply --refresh-index].include?(ARGV.fetch(0, '')) && ARGV.length == 1
  apply_changes = ARGV.first == '--apply'
  refresh_index = ARGV.first == '--refresh-index'

  source_paths = {
    'en' => File.join(ROOT, 'src/csv/en_us/locatexts_en_us.koalocatext_default.csv'),
    'ja' => File.join(ROOT, 'src/csv/ja_jp/locatexts_ja_jp.koalocatext_default.csv'),
    'zh' => File.join(ROOT, 'src/csv/zh_cn/locatexts_zh_cn.koalocatext_default.csv'),
    'ko' => File.join(ROOT, 'work/zh_cn/locatexts_zh_cn.koalocatext_default.csv')
  }
  sources = source_paths.transform_values { |path| indexed_rows(path) }
  english_hits = sources.fetch('en').select do |_id, row|
    row.fetch('Texto').to_s.match?(/\bAskel\b/i)
  end.keys
  raise "English Askel occurrence set changed: #{english_hits.inspect}" unless
    english_hits.sort_by(&:to_i) == ALL_IDS.sort_by(&:to_i)

  current = sources.fetch('ko')
  edits = []
  targets = {}
  ALL_IDS.each do |id|
    en = sources.fetch('en').fetch(id).fetch('Texto')
    ja = sources.fetch('ja').fetch(id).fetch('Texto')
    zh = sources.fetch('zh').fetch(id).fetch('Texto')
    raise "Japanese identity mismatch at #{id}" unless ja.include?('アスケル')
    raise "Chinese identity mismatch at #{id}" unless zh.match?(/阿斯克尔|艾斯克尔|阿斯克/)

    full_name = FULL_IDS.include?(id)
    raise "Chinese full-name mismatch at #{id}" if full_name && !zh.include?('索林')
    expected_source = full_name ? /\bAskel Thorin\b/ : /\bAskel\b/i
    raise "English name mismatch at #{id}" unless en.match?(expected_source)
    old = current.fetch(id).fetch('Texto')
    pattern = full_name ?
      /(?:아스켈|애스켈)\s+(?:소린|토린)(?:\(Askel Thorin\))?/ :
      /(?:아스켈|애스켈)(?:\(Askel\))?/
    matches = old.to_enum(:scan, pattern).count
    raise "expected one Korean name span at #{id}, found #{matches}" unless matches == 1
    label = full_name ? '애스켈 소린(Askel Thorin)' : '애스켈(Askel)'
    proposed = old.sub(pattern, label)
    targets[id] = proposed
    next if proposed == old

    edits << {
      'resource' => 'default', 'ID_Linha' => id, 'Tipo_Variante' => '',
      'entity_key' => ENTITY, 'status' => 'accepted', 'old' => old, 'new' => proposed,
      'evidence' => DECISION
    }
  end
  expected_edit_count = refresh_index ? 0 : 16
  raise "unexpected translation edit count #{edits.length}" unless edits.length == expected_edit_count

  headers = %w[resource ID_Linha Tipo_Variante entity_key status old new evidence]
  manifest_text = CSV.generate(col_sep: "\t", row_sep: "\r\n", force_quotes: true) do |csv|
    csv << headers
    edits.each { |edit| csv << headers.map { |header| edit.fetch(header) } }
  end

  resource_path = source_paths.fetch('ko')
  resource_bytes = File.binread(resource_path)
  resource_hash = Digest::SHA256.hexdigest(resource_bytes)
  resource_updated = resource_bytes
  unless edits.empty?
    temporary_resource = Tempfile.new('askel-thorin-D22001-', '/private/tmp')
    temporary_resource.binmode
    temporary_resource.write(resource_bytes)
    temporary_resource.flush
    edits.each { |edit| replace_with_guarded_tool(temporary_resource.path, edit) }
    resource_updated = File.binread(temporary_resource.path)
    preview_rows = indexed_rows(temporary_resource.path)
    raise 'localization CSV row count changed' unless preview_rows.length == current.length
    raise 'localization preview differs from approved targets' unless
      ALL_IDS.all? { |id| preview_rows.fetch(id).fetch('Texto') == targets.fetch(id) }
    temporary_resource.close!
  end

  fingerprint_updated = nil
  fingerprint_manifest_text = nil
  fingerprint_rows = []
  if refresh_index
    raise "missing edit manifest: #{MANIFEST}" unless File.file?(MANIFEST)
    stored_edits = CSV.read(MANIFEST, headers: true, col_sep: "\t", encoding: 'bom|utf-8')
    raise 'unexpected edit manifest header' unless
      stored_edits.headers == %w[resource ID_Linha Tipo_Variante entity_key status old new evidence]
    manifest_ids = stored_edits.map do |edit|
      raise 'unexpected resource in edit manifest' unless edit.fetch('resource') == 'default'
      raise 'unexpected entity in edit manifest' unless edit.fetch('entity_key') == ENTITY
      raise 'unexpected status in edit manifest' unless edit.fetch('status') == 'accepted'
      edit.fetch('ID_Linha')
    end
    raise 'duplicate edit manifest IDs' unless manifest_ids.uniq == manifest_ids
    raise 'edit manifest contains an out-of-scope ID' unless (manifest_ids - ALL_IDS).empty?
    raise 'edit manifest has an unexpected row count' unless manifest_ids.length == 16
    raise 'unchanged ID 5142 must not have an edit record' if manifest_ids.include?('5142')
    fingerprint_targets = {}
    stored_edits.each do |edit|
      id = edit.fetch('ID_Linha')
      raise "no-op edit manifest record at #{id}" if edit.fetch('old') == edit.fetch('new')
      raise "active translation differs from edit manifest at #{id}" unless
        current.fetch(id).fetch('Texto') == edit.fetch('new')
      fingerprint_targets[id] = current.fetch(id).fetch('Texto')
    end
    fingerprint_updated, fingerprint_rows = apply_fingerprint_updates(
      File.binread(LEDGER), manifest_ids, sources, fingerprint_targets
    )
    raise 'unexpected fingerprint update count' unless fingerprint_rows.length == manifest_ids.length
    fingerprint_manifest_text = render_fingerprint_manifest(fingerprint_rows)
  end

  glossary_bytes = File.binread(GLOSSARY)
  glossary_records = scan_tsv(glossary_bytes)
  glossary_headers = record_values(glossary_bytes, glossary_records.fetch(0))
  glossary_index = glossary_headers.each_with_index.to_h
  glossary_matches = glossary_records.drop(1).select do |record|
    record_values(glossary_bytes, record).fetch(glossary_index.fetch('entity_key')) == ENTITY
  end
  raise "expected one glossary row, found #{glossary_matches.length}" unless glossary_matches.length == 1
  glossary_record = glossary_matches.first
  old_glossary = record_values(glossary_bytes, glossary_record)
  glossary = old_glossary.dup
  glossary[glossary_index.fetch('korean_canonical')] = '애스켈 소린(Askel Thorin)'
  glossary[glossary_index.fetch('english_aliases')] = 'Askel'
  glossary[glossary_index.fetch('korean_variants')] = '아스켈 소린|아스켈 토린|아스켈|애스켈 소린|애스켈'
  glossary[glossary_index.fetch('evidence_ids')] =
    "D-20834|D-22001|#{ALL_IDS.map { |id| "default:#{id}" }.join('|')}"
  glossary[glossary_index.fetch('notes')] =
    'Local alchemist; English identifies Askel Thorin and Askel, Japanese アスケル supports the name reading, and Chinese corroborates identity. The user reports that in-game pronunciation sounds closer to 애스켈. Use 애스켈 소린(Askel Thorin) and 애스켈(Askel), pairing every source occurrence. D-22001 supersedes D-20834 only for Korean pronunciation; retain 소린.'
  glossary_updated = replace_table_fields(glossary_bytes, glossary_record, glossary)
  raise 'glossary update missing' if !refresh_index && glossary_updated == glossary_bytes
  raise 'glossary changed during index-only refresh' if refresh_index && glossary_updated != glossary_bytes

  occurrence_bytes = File.binread(OCCURRENCES)
  occurrence_records = scan_tsv(occurrence_bytes)
  occurrence_headers = record_values(occurrence_bytes, occurrence_records.fetch(0))
  occurrence_index = occurrence_headers.each_with_index.to_h
  indexed = occurrence_records.drop(1).map do |record|
    [record, record_values(occurrence_bytes, record)]
  end
  target_records = indexed.select do |_record, values|
    values.fetch(occurrence_index.fetch('entity_key')) == ENTITY &&
      values.fetch(occurrence_index.fetch('resource')) == 'default' &&
      ALL_IDS.include?(values.fetch(occurrence_index.fetch('ID_Linha')))
  end
  existing_ids = target_records.map do |_record, values|
    values.fetch(occurrence_index.fetch('ID_Linha'))
  end
  expected_existing = refresh_index ? ALL_IDS : FULL_IDS
  raise "existing occurrence rows changed: #{existing_ids.inspect}" unless
    existing_ids.sort_by(&:to_i) == expected_existing.sort_by(&:to_i)

  patches = []
  snapshot_records = indexed.select do |_record, values|
    values.fetch(occurrence_index.fetch('resource')) == 'default' &&
      ALL_IDS.include?(values.fetch(occurrence_index.fetch('ID_Linha')))
  end
  snapshot_records.each do |record, old_values|
    id = old_values.fetch(occurrence_index.fetch('ID_Linha'))
    values = old_values.dup
    values[occurrence_index.fetch('korean_current')] = targets.fetch(id)
    if values.fetch(occurrence_index.fetch('entity_key')) == ENTITY
      values[occurrence_index.fetch('matched_english')] =
        FULL_IDS.include?(id) ? 'Askel|Askel Thorin' : 'Askel'
      values[occurrence_index.fetch('status')] = 'accepted'
      values[occurrence_index.fetch('evidence')] = DECISION
    end
    record.fetch(:fields).each_with_index do |span, field_index|
      next if values[field_index] == old_values[field_index]
      patches << [span, occurrence_bytes.byteslice(span), encode_field(values[field_index]).b]
    end
  end

  new_rows = (ALL_IDS - existing_ids).map do |id|
    values = [
      ENTITY, 'default', id, '', FULL_IDS.include?(id) ? 'Askel|Askel Thorin' : 'Askel',
      sources.fetch('en').fetch(id).fetch('Texto'), targets.fetch(id), 'accepted', DECISION
    ]
    raise "incomplete occurrence at #{id}" unless values.length == occurrence_headers.length
    values
  end
  occurrence_updated = occurrence_bytes.dup
  patches.sort_by { |span, _old, _new| -span.begin }.each do |span, _old, replacement|
    occurrence_updated[span] = replacement
  end
  appended_rows = new_rows.map do |values|
    values.map { |value| encode_field(value) }.join("\t") + "\r\n"
  end.join.b
  occurrence_updated << "\r\n".b unless occurrence_updated.empty? ||
    occurrence_updated.end_with?("\n".b)
  occurrence_updated << appended_rows

  verified_records = scan_tsv(occurrence_updated)
  verified = verified_records.drop(1).map do |record|
    record_values(occurrence_updated, record)
  end
  verified_targets = verified.select do |values|
    values.fetch(occurrence_index.fetch('entity_key')) == ENTITY &&
      values.fetch(occurrence_index.fetch('resource')) == 'default' &&
      ALL_IDS.include?(values.fetch(occurrence_index.fetch('ID_Linha')))
  end
  raise 'occurrence index does not cover all 17 IDs' unless
    verified_targets.map { |values| values.fetch(occurrence_index.fetch('ID_Linha')) }.sort_by(&:to_i) ==
      ALL_IDS.sort_by(&:to_i)
  raise 'occurrence index snapshots differ from active translations' unless
    verified_targets.all? do |values|
      values.fetch(occurrence_index.fetch('korean_current')) ==
        current.fetch(values.fetch(occurrence_index.fetch('ID_Linha'))).fetch('Texto').then do |row_text|
          # `current` is the pre-edit snapshot; use the proposed value for this bounded change.
          targets.fetch(values.fetch(occurrence_index.fetch('ID_Linha')), row_text)
        end
    end
  raise 'occurrence index row count is unexpected' unless
    verified.length == indexed.length + new_rows.length

  original_non_target = indexed.reject do |_record, values|
    values.fetch(occurrence_index.fetch('resource')) == 'default' &&
      ALL_IDS.include?(values.fetch(occurrence_index.fetch('ID_Linha')))
  end.map(&:last)
  verified_non_target = verified.reject do |values|
    values.fetch(occurrence_index.fetch('resource')) == 'default' &&
      ALL_IDS.include?(values.fetch(occurrence_index.fetch('ID_Linha')))
  end
  raise 'unrelated occurrence rows changed' unless original_non_target == verified_non_target

  if apply_changes
    File.binwrite(MANIFEST, manifest_text)
    raise 'active localization CSV changed after preflight' unless
      Digest::SHA256.file(resource_path).hexdigest == resource_hash
    write_atomic_with_backup(
      resource_path, resource_updated, File.join(BACKUP, File.basename(resource_path))
    )
    write_atomic_with_backup(
      GLOSSARY, glossary_updated, File.join(BACKUP, File.basename(GLOSSARY))
    )
    write_atomic_with_backup(
      OCCURRENCES, occurrence_updated, File.join(BACKUP, File.basename(OCCURRENCES))
    )
  elsif refresh_index
    if occurrence_updated != occurrence_bytes
      refresh_backup = File.join(BACKUP, 'post-translation-index-refresh', File.basename(OCCURRENCES))
      write_atomic_with_backup(OCCURRENCES, occurrence_updated, refresh_backup)
    end
    if fingerprint_updated != File.binread(LEDGER)
      write_atomic_with_backup(
        LEDGER, fingerprint_updated, File.join(BACKUP, File.basename(LEDGER))
      )
    end
    if File.exist?(FINGERPRINT_MANIFEST)
      existing_manifest = CSV.read(
        FINGERPRINT_MANIFEST, headers: true, col_sep: "\t", encoding: 'bom|utf-8'
      )
      expected_fingerprints = fingerprint_rows.to_h { |row| [row.fetch(1), row.fetch(3)] }
      recorded_fingerprints = existing_manifest.to_h do |row|
        [row.fetch('id'), row.fetch('new_source_fingerprint')]
      end
      raise 'fingerprint manifest no longer matches the reviewed IDs' unless
        recorded_fingerprints == expected_fingerprints
    else
      write_new_or_same(FINGERPRINT_MANIFEST, fingerprint_manifest_text)
    end
    puts "Refreshed occurrence snapshots for #{snapshot_records.length} linked rows."
    puts "Refreshed source fingerprints for #{fingerprint_rows.length} changed IDs."
  else
    puts "CHECK PASS: #{ALL_IDS.length} English occurrences; #{edits.length} Korean cell edits; #{new_rows.length} occurrence rows to add."
  end
  puts "Reviewed #{ALL_IDS.length} source occurrences; changed #{edits.length} Korean cells; added #{new_rows.length} occurrence rows."
end

main if $PROGRAM_NAME == __FILE__
