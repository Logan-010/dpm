module Data.DPM.Crypto where

import Control.Monad (unless)
import Crypto.Sign.Ed25519 (PublicKey, Signature)
import Crypto.Sign.Ed25519 qualified as ED
import Data.ByteString (ByteString)

verify :: PublicKey -> ByteString -> Signature -> IO ()
verify pk msg sig = unless (ED.dverify pk msg sig) $ fail "Invalid signature"

