#!/usr/bin/env ruby

require 'json'
require_relative 'standardize-aster-spelling-D22002'

module AsterSpellingD22002Test
  module_function

  def assert(condition, message)
    raise message unless condition
  end

  rows = AsterSpellingD22002.reviewed_rows
  assert(rows.length == 48, 'expected all 48 English Aster source rows')
  assert(AsterSpellingD22002.edits.empty?, 'legacy Aster spellings remain')

  by_key = rows.to_h { |row| [[row.fetch('resource'), row.fetch('ID_Linha')], row] }
  assert(
    by_key.fetch(['base', '502']).fetch('new') == '애스터(Aster)의 역사',
    'Aster History did not use the selected spelling'
  )
  assert(
    by_key.fetch(['default', '40136']).fetch('new').include?('애스터의 정당한'),
    'the Aster inscription did not use the selected spelling'
  )
  assert(
    by_key.fetch(['default', '43887']).fetch('new').start_with?('애스터의'),
    'Aster Inheritance spelling was not normalized'
  )

  astor = read_rows(inventory_paths(AsterSpellingD22002::ROOT, 'en_us', 'default'))
    .find { |row| row.fetch('ID_Linha') == '6556' }
  assert(astor.fetch('Texto').include?('Astor Colliane'), 'Astor exclusion fixture changed')
  assert(!astor.fetch('Texto').match?(AsterSpellingD22002::ENGLISH_ASTER),
         'Astor must not enter the Aster source scope')

  puts 'PASS: all exact Aster rows use 애스터; Astor remains outside scope'
end
