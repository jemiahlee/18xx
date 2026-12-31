# frozen_string_literal: true

require 'spec_helper'
require './spec/support/price_protection_auto_buy'

describe Engine::Game::G1832::Game do
  describe 'option_diesels' do
    include_examples 'auto buy during price protection',
                     fixture: '1832/option_diesels', action: 1151, president: 'Player 2', corporation: 'CSX'
  end
end
