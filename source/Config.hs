{-# LANGUAGE OverloadedStrings #-}

module Config where

import Control.Exception (catch, throw)
import Data.Aeson (FromJSON (..), decode, encode)
import Data.Aeson.Types (ToJSON)
import Data.ByteString.Char8 qualified as BC
import Data.ByteString.Lazy qualified as BL
import GHC.Generics (Generic)
import System.Environment (getEnv)
import System.FilePath ((</>))
import System.IO.Error (isDoesNotExistError)
import System.Info (os)

data Config = Config
  { host :: String,
    port :: Int,
    https :: Bool,
    cert :: Maybe String,
    key :: Maybe String,
    packageDir :: String,
    subsources :: [String]
  }
  deriving (Show, Eq, Generic)

instance FromJSON Config where

instance ToJSON Config

saveTo :: Config -> FilePath -> IO ()
saveTo config path = BC.writeFile path $ BC.toStrict $ encode config

loadFrom :: FilePath -> IO Config
loadFrom path = catch loadConfig ehandle
  where
    loadConfig =
      BL.readFile path >>= \c -> case decode c of
        Just d -> pure d
        Nothing -> fail "Invalid config"
    ehandle e
      | isDoesNotExistError e =
          defaultConfig >>= \d -> saveTo d path >> pure d
      | otherwise = throw e
    dirBase = getEnv (if os == "windows" then "USERPROFILE" else "HOME")
    defaultConfig =
      dirBase >>= \d ->
        pure $ Config "::" 9918 False Nothing Nothing (d </> ".dpmsrc" </> "pkg") []
