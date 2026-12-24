# frozen_string_literal: true

require_relative '../../share_pool'

module Engine
  module Game
    module G1832
      class SharePool < Engine::SharePool
        def change_president(presidents_share, swap_to, president, _previous_president = nil)
          return if presidents_share.owner == president

          incoming = president.shares_of(presidents_share.corporation).reject(&:president)

          certificates_totalling(presidents_share.corporation, incoming, presidents_share.percent).each do |share|
            move_share(share, swap_to)
          end
          move_share(presidents_share, president)
        end

        def handle_partial(bundle, from, to)
          corporation = bundle.corporation
          difference = bundle.shares.sum(&:percent) - bundle.percent
          certificates = from.shares_of(corporation).reject(&:president)

          certificates_totalling(corporation, certificates, difference).each { |share| move_share(share, to) }
        end

        private

        def certificates_totalling(corporation, shares, percent)
          vp_certs, regular = shares.partition(&:vice_president_cert?)
          share_percent = corporation.share_percent

          (0..vp_certs.size).each do |count|
            vp_taken = vp_certs.take(count)
            remainder = percent - vp_taken.sum(&:percent)
            next if remainder.negative? || (remainder % share_percent).positive?

            regular_count = (remainder.to_f / share_percent).floor
            return vp_taken + regular.take(regular_count) if regular_count <= regular.size
          end

          raise GameError, "#{corporation.name} has no certificates totalling #{percent}% to move"
        end
      end
    end
  end
end
