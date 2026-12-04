{-# LANGUAGE DataKinds #-}
{-# LANGUAGE DeriveGeneric #-}

module Data.DPM.Manifest (Manifest (..), Note (..), Hash, newHash, innerHash, validate) where

import Control.Monad (unless)
import Data.Aeson (FromJSON (parseJSON), Value (String))
import Data.Aeson.Types (prependFailure, typeMismatch)
import Data.ByteString (ByteString)
import qualified Data.ByteString as BS
import Data.Foldable (forM_)
import Data.Map (Map)
import qualified Data.Map as Map
import qualified Data.Text as T
import GHC.Generics (Generic)
import System.FilePath ((</>))
import qualified System.Hash as H
import qualified System.Info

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

instance FromJSON Hash where
  parseJSON (String t) = case H.decodeHex $ T.unpack t of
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

validate :: FilePath -> Manifest -> IO ()
validate base manifest = do
  unless (os manifest == sysOs && arch manifest == sysArch) $
    fail $
      "Unsupported OS/Arch pair, expected (" ++ sysOs ++ ", " ++ sysArch ++ "), got (" ++ os manifest ++ ", " ++ arch manifest ++ ")."
  forM_ (Map.toList $ executable manifest) $ \(k, v) ->
    checkHash (base </> k) $ innerHash v
  forM_ (Map.toList $ library manifest) $ \(k, v) ->
    checkHash (base </> k) $ innerHash v
  forM_ (Map.toList $ resource manifest) $ \(k, v) ->
    checkHash (base </> k) $ innerHash $ hash v
  forM_ (Map.toList $ configuration manifest) $ \(k, v) ->
    checkHash (base </> k) $ innerHash $ hash v
  where
    sysArch = System.Info.arch
    sysOs = System.Info.arch
    checkHash path expected = H.hash path >>= \h -> unless (h == expected) $ fail "Hashes don't match"
