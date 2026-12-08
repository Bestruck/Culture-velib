<?php
/**
 * Plugin Name:      Culture Vélib — Carte de test (application)
 * Description:      Paiement par carte SIMULÉ pour l'application mobile. Aucun argent, aucun numéro de carte : l'appli n'envoie qu'un jeton de test.
 * Version:          1.0.0
 * Author:           Groupe Culture Vélib
 * Requires Plugins: woocommerce
 */

defined( 'ABSPATH' ) || exit;

add_action(
	'plugins_loaded',
	function () {
		if ( ! class_exists( 'WC_Payment_Gateway' ) ) {
			return;
		}

		class CV_Carte_Test extends WC_Payment_Gateway {

			public function __construct() {
				$this->id                 = 'cv_carte_test';
				$this->method_title       = 'Carte de test (application)';
				$this->method_description = 'Paiement simulé, actif seulement en environnement local.';
				$this->title              = 'Carte bancaire (test)';
				$this->has_fields         = false;
				$this->supports           = array( 'products' );
				$this->enabled            = 'yes';
			}

			// Garde-fou : jamais proposé sur un site en ligne, sinon n'importe qui « paierait » sans payer.
			public function is_available() {
				return 'local' === wp_get_environment_type() && parent::is_available();
			}

			public function process_payment( $order_id ) {
				// La Store API remplit $_POST avec le payment_data envoyé par l'application.
				$jeton = sanitize_key( wp_unslash( $_POST['cv_jeton'] ?? '' ) ); // phpcs:ignore WordPress.Security.NonceVerification

				if ( 'test_accepte' !== $jeton ) {
					throw new Exception( 'test_refuse' === $jeton ? 'Carte refusée (simulation).' : 'Jeton de test invalide.' );
				}
				$order = wc_get_order( $order_id );
				$order->payment_complete( 'simulation-' . $order_id );
				$order->add_order_note( "Paiement simulé depuis l'application mobile." );
				if ( WC()->cart ) {
					WC()->cart->empty_cart();
				}
				return array( 'result' => 'success', 'redirect' => $this->get_return_url( $order ) );
			}
		}

		add_filter(
			'woocommerce_payment_gateways',
			function ( $passerelles ) {
				$passerelles[] = 'CV_Carte_Test';
				return $passerelles;
			}
		);
	},
	20
);
