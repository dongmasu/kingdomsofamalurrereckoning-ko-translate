#!/usr/bin/env ruby

require 'digest'
require 'fileutils'
require_relative 'build-proper-name-inventory'

ROOT = File.expand_path('../../..', __dir__)
LEDGER = File.join(__dir__, 'dialogue-context-review-ledger.tsv')
OCCURRENCES = File.join(
  ROOT, 'work/zh_cn/translation-reference/glossary/proper-name-occurrences.tsv'
)
BACKUP_DIR = '/private/tmp/ko-translate-backups/20261209/dialogue-naturalness'
LANGUAGE_PATHS = {
  'en' => File.join(ROOT, 'src/csv/en_us/locatexts_en_us.koalocatext_default.csv'),
  'ja' => File.join(ROOT, 'src/csv/ja_jp/locatexts_ja_jp.koalocatext_default.csv'),
  'zh' => File.join(ROOT, 'src/csv/zh_cn/locatexts_zh_cn.koalocatext_default.csv'),
  'ko' => File.join(ROOT, 'work/zh_cn/locatexts_zh_cn.koalocatext_default.csv')
}.freeze

TARGETS = {
  '280' => [
    '페이(Fae)인 엔가드(Engard)는 용맹의 챔피언(Champion of Valor)으로, 몇 년 전 용맹의 집(House of Valor)에서 바라니(Varani) 전사에게 패배했다.',
    '페이(Fae)인 엔가드(Engard)는 용맹의 챔피언(Champion of Valor)이었어. 몇 년 전 용맹의 집(House of Valor)에서 바라니(Varani) 전사에게 패했지.'
  ],
  '2463' => [
    '그것을 쓰러뜨리면 몸체에서 코라 꽃잎(Kora Petal)을 딸 수 있다.',
    '그걸 쓰러뜨리면 몸에서 코라 꽃잎(Kora Petal)을 딸 수 있어.'
  ],
  '6277' => [
    '저주에 걸린 알마인(Almain)은 정신은 변하지 않았지만 고통을 호소한다. 연구할 가치가 있어 보여서 그를 계속 붙잡아 두고 있다.',
    '그 알마인(Almain)은 저주에 걸렸지만 정신은 멀쩡해. 그래도 고통을 호소하고 있지. 연구할 가치가 있어 보여서 계속 붙잡아 두고 있어.'
  ],
  '16325' => [
    "우린 이런 동족들을 '나르카(Narca)'라 부른다. 알세룬드(Alserund) 사막을 떠돌며 가까이 오는 자를 공격하지. 친구와 적도 구분하지 못해.",
    '우린 이런 동족을 나르카(Narca)라고 불러. 알세룬드(Alserund) 사막을 떠돌며 가까이 오는 사람은 누구든 공격해. 친구와 적도 구분하지 못해.'
  ],
  '18570' => [
    '챔피언이 돌아오면 엔가드 교단(Circle of Engard)이 다시 무기를 들고, 우리 전투 의식이 대지를 뒤흔들 것이다.',
    '챔피언이 돌아오면 엔가드 교단(Circle of Engard)이 다시 무기를 들고, 우리 전투 의식이 대지를 뒤흔들 거야.'
  ],
  '21616' => [
    '우리 서클에서는 이를 나르카(Narca)의 병증이라 부른다. 마법의 성질을 띤 저주다. 걸린 자에게는 설득도 협상도 통하지 않는다.',
    '우리 서클에선 이걸 나르카(Narca)의 병증이라고 불러. 마법으로 인한 저주야. 저주에 걸린 사람에겐 설득도 협상도 통하지 않아.'
  ],
  '26828' => [
    '잉그레스 동굴(Caverns of Ingress)에 있는 인장석 세 개를 활성화해야 한다. 폭포, 기둥, 나무가 각각의 표식이다.',
    '잉그레스 동굴(Caverns of Ingress)에 있는 인장석 세 개를 활성화해야 해. 폭포와 기둥, 나무가 각각 표식이야.'
  ],
  '33649' => [
    '의식이 끝나면 덩굴투성이 괴수가 나타나 너에게 도전할 것이다. 그 괴수를 물리치면 저주가 영구히 풀린다.',
    '의식이 끝나면 덩굴로 뒤덮인 괴수가 나타나 너와 맞붙을 거야. 그 괴수를 쓰러뜨리면 저주가 영원히 풀려.'
  ],
  '34203' => [
    '잉그레스 동굴(Caverns of Ingress)에서 코라 꽃잎(Kora Petal)을 찾아와야 한다. 용맹의 의식(Rite of Valor)을 마치면 덩굴투성이 괴수가 깨어날 것이다.',
    '잉그레스 동굴(Caverns of Ingress)에서 코라 꽃잎(Kora Petal)을 가져와야 해. 용맹의 의식(Rite of Valor)을 마치면 덩굴로 뒤덮인 괴수가 깨어날 거야.'
  ],
  '37473' => [
    '그레이트 스파인(Great Spine) 기슭의 잉그레스 동굴(Caverns of Ingress)로 가라. 그 안에 에라시(Erathi) 인장석이 세 개 있다.',
    '그레이트 스파인(Great Spine) 기슭의 잉그레스 동굴(Caverns of Ingress)로 가. 그 안에 에라시(Erathi) 인장석이 세 개 있어.'
  ],
  '44569' => [
    '데티어(Detyre)에서 우리 세력이 빠르게 줄어들고 있음을 알고 있다.',
    '데티어(Detyre)에서 우리 세력이 빠르게 줄어들고 있다는 걸 알고 있어.'
  ],
  '59383' => [
    '돌을 활성화할 때마다 네 몸에 저주를 걸고, 약해진 상태에서 상대할 적들을 불러낸다.',
    '인장석은 하나씩 활성화할 때마다 네 몸에 저주를 걸고, 네가 약해진 틈을 타 싸울 적을 불러내.'
  ],
  '56784' => [
    '페이(Fae)의 전통에 따라 그 전당의 지배권은 그 필멸자에게 넘어갔고, 페이(Fae)는 떠날 수밖에 없었다.',
    '페이(Fae)의 전통에 따라 용맹의 집(House of Valor)의 지배권은 그 필멸자에게 넘어갔어. 페이(Fae)는 떠날 수밖에 없었지.'
  ]
}.freeze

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

def table_by_id(path)
  rows = read_rows(path)
  rows.to_h { |row| [row.fetch('ID_Linha'), row.fetch('Texto')] }
end

def apply_patches(bytes, patches)
  updated = bytes.dup
  patches.sort_by { |span, _old, _replacement| -span.begin }.each do |span, old, replacement|
    raise 'target bytes changed during preflight' unless updated.byteslice(span) == old
    updated[span] = replacement
  end
  updated
end

def atomic_write(path, bytes, backup_path)
  original = File.binread(path)
  FileUtils.mkdir_p(File.dirname(backup_path))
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

tables = LANGUAGE_PATHS.to_h { |language, path| [language, table_by_id(path)] }
TARGETS.each do |id, (old_text, new_text)|
  raise "source row missing for #{id}" unless %w[en ja zh].all? { |language| tables.fetch(language).key?(id) }
  actual = tables.fetch('ko').fetch(id)
  raise "unexpected current Korean text at #{id}" unless actual == new_text
  raise "no-op target at #{id}" if old_text == new_text
end

ledger_path = LEDGER
ledger_bytes = File.binread(ledger_path)
ledger_records = scan_tsv(ledger_bytes)
ledger_header = record_values(ledger_bytes, ledger_records.fetch(0))
ledger_columns = ledger_header.each_with_index.to_h
%w[resource id source_fingerprint].each do |column|
  raise "missing ledger column #{column}" unless ledger_columns.key?(column)
end
ledger_patches = []
ledger_seen = []
fingerprint_manifest = []
ledger_records.drop(1).each do |record|
  values = record_values(ledger_bytes, record)
  next unless values.fetch(ledger_columns.fetch('resource')) == 'default'
  id = values.fetch(ledger_columns.fetch('id'))
  next unless TARGETS.key?(id)
  raise "duplicate ledger ID #{id}" if ledger_seen.include?(id)
  ledger_seen << id
  old_text, new_text = TARGETS.fetch(id)
  fingerprint_values = %w[en ja zh].map { |language| tables.fetch(language).fetch(id) }
  old_fingerprint = Digest::SHA256.hexdigest((fingerprint_values + [old_text]).join("\0"))
  new_fingerprint = Digest::SHA256.hexdigest((fingerprint_values + [new_text]).join("\0"))
  span = record.fetch(:fields).fetch(ledger_columns.fetch('source_fingerprint'))
  current_fingerprint = decode_field(ledger_bytes, span)
  unless [old_fingerprint, new_fingerprint].include?(current_fingerprint)
    raise "unexpected prior ledger fingerprint at #{id}"
  end
  if current_fingerprint == old_fingerprint
    ledger_patches << [span, ledger_bytes.byteslice(span), new_fingerprint.b]
  end
  fingerprint_manifest << [id, old_fingerprint, new_fingerprint]
end
raise "ledger ID coverage mismatch: #{ledger_seen.sort_by(&:to_i).inspect}" unless
  ledger_seen.sort_by(&:to_i) == TARGETS.keys.sort_by(&:to_i)
ledger_updated = apply_patches(ledger_bytes, ledger_patches)

occurrence_bytes = File.binread(OCCURRENCES)
occurrence_records = scan_tsv(occurrence_bytes)
occurrence_header = record_values(occurrence_bytes, occurrence_records.fetch(0))
occurrence_columns = occurrence_header.each_with_index.to_h
%w[resource ID_Linha korean_current].each do |column|
  raise "missing occurrence column #{column}" unless occurrence_columns.key?(column)
end
occurrence_patches = []
snapshot_counts = Hash.new(0)
occurrence_records.drop(1).each do |record|
  values = record_values(occurrence_bytes, record)
  next unless values.fetch(occurrence_columns.fetch('resource')) == 'default'
  id = values.fetch(occurrence_columns.fetch('ID_Linha'))
  next unless TARGETS.key?(id)
  snapshot_span = record.fetch(:fields).fetch(occurrence_columns.fetch('korean_current'))
  snapshot = decode_field(occurrence_bytes, snapshot_span)
  old_text, new_text = TARGETS.fetch(id)
  raise "unexpected occurrence snapshot at #{id}" unless [old_text, new_text].include?(snapshot)
  snapshot_counts[id] += 1
  if snapshot == old_text
    occurrence_patches << [snapshot_span, occurrence_bytes.byteslice(snapshot_span), encode_field(new_text).b]
  end
end
occurrences_updated = apply_patches(occurrence_bytes, occurrence_patches)

if ledger_updated != ledger_bytes
  atomic_write(LEDGER, ledger_updated, File.join(BACKUP_DIR, File.basename(LEDGER)))
end
if occurrences_updated != occurrence_bytes
  atomic_write(
    OCCURRENCES, occurrences_updated,
    File.join(BACKUP_DIR, File.basename(OCCURRENCES))
  )
end

puts "Refreshed #{ledger_patches.length} ledger fingerprints for #{ledger_seen.length} IDs."
puts "Refreshed #{occurrence_patches.length} occurrence snapshots across #{snapshot_counts.length} IDs."
puts "Snapshot rows by ID: #{snapshot_counts.sort_by { |id, _count| id.to_i }.map { |id, count| "#{id}=#{count}" }.join(', ')}"
puts "Fingerprint manifest: #{fingerprint_manifest.map { |id, old_hash, new_hash| "#{id}:#{old_hash}->#{new_hash}" }.join(', ')}"
