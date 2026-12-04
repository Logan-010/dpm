{-# LANGUAGE DataKinds #-}

module Crypto.DPM (hash, decodeHex, encodeHex, sign, verify, generatePair) where

import BLAKE3 qualified as B3
import Control.Monad (unless)
import Crypto.Sign.Ed25519 (PublicKey, SecretKey, Signature, createKeypair)
import Crypto.Sign.Ed25519 qualified as ED
import Data.ByteArray qualified as BA
import Data.ByteString (ByteString)
import Data.ByteString qualified as BS
import Data.Char (digitToInt, intToDigit, isHexDigit)
import GHC.IO.IOMode (IOMode (ReadMode))
import System.IO (withBinaryFile)

decodeHex :: String -> Maybe ByteString
decodeHex = fmap BS.pack . go
  where
    go [] = Just []
    go (a : b : rest)
      | isHexDigit a && isHexDigit b =
          (fromIntegral (digitToInt a * 16 + digitToInt b) :)
            <$> go rest
    go _ = Nothing

encodeHex :: ByteString -> String
encodeHex = concatMap encodeByte . BS.unpack
  where
    encodeByte b =
      [ intToDigit (fromIntegral b `div` 16),
        intToDigit (fromIntegral b `mod` 16)
      ]

hash :: FilePath -> IO ByteString
hash path = withBinaryFile path ReadMode $ \f ->
  let go hsh = do
        BS.hGet f chunkSize >>= \b ->
          if BS.null b
            then pure $ B3.finalize hsh
            else go $! B3.update hsh [b]
   in go (B3.init Nothing) >>= \hs ->
        pure $ BA.convert (hs :: B3.Digest 32)
  where
    chunkSize = 32 * 1024

generatePair :: IO (PublicKey, SecretKey)
generatePair = createKeypair

verify :: PublicKey -> ByteString -> Signature -> IO ()
verify pk msg sig = unless (ED.dverify pk msg sig) $ fail "Invalid signature"

sign :: SecretKey -> ByteString -> Signature
sign = ED.dsign
