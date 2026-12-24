# frozen_string_literal: true

require 'spec_helper'
require_relative 'system_context'

module Engine
  describe Game::G1832::Game do
    let(:game) { Game::G1832::Game.new(%w[a b c]) }

    describe 'a presidency change in a system with a vice-president certificate' do
      include_context 'with a system formed from ACL and SALR'

      let(:vp_cert) { system.vice_president_certs.first }

      def regular_shares(count)
        system.ipo_shares.reject(&:president).first(count)
      end

      def move(entity, shares)
        shares.each { |share| share.transfer(entity) }
      end

      def holdings(entity)
        entity.shares_of(system).sum(&:percent)
      end

      def holders
        [player_a, player_b, player_c, game.share_pool]
      end

      it 'leaves the shares of every holder matching what share holders records' do
        move(player_c, [vp_cert, *regular_shares(2)])

        expect(holders.map { |holder| system.share_holders[holder] }).to eq(holders.map { |holder| holdings(holder) })
      end

      context 'when a sale hands the presidency to a player holding a vice-president certificate' do
        before do
          move(player_a, regular_shares(1))
          move(player_c, [vp_cert, *regular_shares(2)])
          act_as(player_a)
          sell(player_a, game.sellable_bundles(player_a, system).find { |bundle| bundle.percent == 5 })
        end

        it 'gives the old president exactly the 20% of the president\'s certificate' do
          expect(game.exception).to be_nil
          expect(system.owner).to eq(player_c)
          expect(holdings(player_a)).to eq(20)
          expect(holdings(player_c)).to eq(25)
        end

        it 'keeps share holders in step with the certificates' do
          expect(holders.map { |holder| system.share_holders[holder] }).to eq(holders.map { |holder| holdings(holder) })
        end
      end

      context 'when a purchase takes the presidency' do
        before do
          move(player_c, [vp_cert, *regular_shares(1)])
          act_as(player_c)
          share = regular_shares(1).first
          game.process_action(Action::BuyShares.new(player_c, shares: [share], share_price: share.price_per_share, percent: 5))
        end

        it 'passes exactly 20% to the old president' do
          expect(game.exception).to be_nil
          expect(system.owner).to eq(player_c)
          expect(holdings(player_a)).to eq(20)
          expect(holdings(player_c)).to eq(25)
        end

        it 'keeps share holders in step with the certificates' do
          expect(holders.map { |holder| system.share_holders[holder] }).to eq(holders.map { |holder| holdings(holder) })
        end
      end

      context 'when the president also holds a vice-president certificate' do
        before do
          move(player_a, [vp_cert])
          move(player_c, regular_shares(4))
          act_as(player_a)
        end

        def offered_with_presidents_certificate
          game.sellable_bundles(player_a, system).select(&:presidents_share).map(&:percent)
        end

        it 'does not offer a sale that leaves the seller tied with the next holder and so still president' do
          expect(holdings(player_a)).to eq(30)
          expect(holdings(player_c)).to eq(25)
          expect(offered_with_presidents_certificate).to eq([10, 15, 20])
        end

        it 'hands over the presidency when part of the president\'s certificate is sold' do
          partial = game.sellable_bundles(player_a, system).find { |bundle| bundle.presidents_share && bundle.percent == 10 }
          sell(player_a, partial)

          expect(game.exception).to be_nil
          expect(system.owner).to eq(player_c)
          expect(holders.map { |holder| system.share_holders[holder] }).to eq(holders.map { |holder| holdings(holder) })
        end
      end

      context 'when the president sells part of the president\'s certificate with a vice-president certificate in the market' do
        before do
          vp_cert.transfer(game.share_pool)
          move(player_a, regular_shares(1))
          move(player_c, regular_shares(3))
          act_as(player_a)
          sell(player_a, game.sellable_bundles(player_a, system).find { |bundle| bundle.percent == 10 })
        end

        it 'returns exactly the unsold 15% to the seller, in 5% shares' do
          expect(game.exception).to be_nil
          expect(system.owner).to eq(player_c)
          expect(holdings(player_a)).to eq(15)
          expect(player_a.shares_of(system).map(&:percent)).to eq([5, 5, 5])
          expect(game.share_pool.shares_of(system)).to include(vp_cert)
        end

        it 'keeps share holders in step with the certificates' do
          expect(holders.map { |holder| system.share_holders[holder] }).to eq(holders.map { |holder| holdings(holder) })
        end
      end
    end
  end
end
