{-# LANGUAGE DeriveGeneric #-}

module Data.DPM.Manifest (Manifest(..), Note(..), Hash, newHash, innerHash) where

import Data.Aeson (FromJSON (parseJSON), Value (String))
import Data.Aeson.Types (prependFailure, typeMismatch)
import Data.ByteString (ByteString)
import qualified Data.ByteString as BS
import Data.Char (isHexDigit)
import Data.Map (Map)
import qualified Data.Text as T
import Data.Text.Internal.Read (digitToInt)
import GHC.Generics (Generic)

newtype Hash = Hash ByteString deriving (Show, Eq)

newHash :: ByteString -> Either String Hash
newHash bs
  | BS.length bs /= 32 = Left "Hash not 32 bytes."
  | otherwise = Right $ Hash bs

innerHash :: Hash -> ByteString
innerHash (Hash b) = b

data Note = Note
  { parent :: String,
    hash :: Hash
  }
  deriving (Show, Eq, Generic)

data Manifest = Manifest
  { name :: String,
    description :: String,
    arch :: String,
    os :: String,
    executable :: Map String Hash,
    library :: Map String Hash,
    resource :: Map String Note,
    configuration :: Map String Note
  }
  deriving (Show, Eq, Generic)

decodeHex :: String -> Maybe ByteString
decodeHex = fmap BS.pack . go
  where
    go [] = Just []
    go (a : b : rest)
      | isHexDigit a && isHexDigit b =
          (fromIntegral (digitToInt a * 16 + digitToInt b) :)
            <$> go rest
    go _ = Nothing

instance FromJSON Hash where
  parseJSON (String t) = case decodeHex $ T.unpack t of
    Just bs
      | BS.length bs == 32 -> pure $ Hash bs
      | otherwise -> fail "Hex not 32 bytes"
    Nothing -> fail "Invalid hex"
  parseJSON invalid =
    prependFailure
      "parsing Hash failed, "
      (typeMismatch "String" invalid)

instance FromJSON Note

instance FromJSON Manifest
