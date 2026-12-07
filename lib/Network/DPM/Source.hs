{-# LANGUAGE OverloadedStrings #-}

module Network.DPM.Source (newClient, Result (..), searchFor, fetch) where

import Control.Monad (unless)
import Data.Aeson (FromJSON, ToJSON, decode)
import Data.ByteString.Char8 qualified as BS
import Data.ByteString.Lazy qualified as LBS
import Data.DPM.Manifest (Hash, innerHash)
import GHC.Generics (Generic)
import Network.HTTP.Client (Manager, Request (path), Response (responseBody, responseStatus), httpLbs, newManager, parseRequest)
import Network.HTTP.Client.TLS (tlsManagerSettings)
import Network.HTTP.Types (urlEncode)
import Network.HTTP.Types.Status (status200)
import Crypto.DPM (encodeHex)

newClient :: IO Manager
newClient = newManager tlsManagerSettings

data Result = Result
  { name :: String,
    description :: String,
    version :: String,
    hash :: Hash
  }
  deriving (Show, Eq, Generic)

instance FromJSON Result

instance ToJSON Result

appendPath :: Request -> BS.ByteString -> Request
appendPath req suffix =
  req
    { path =
        BS.dropWhileEnd (== '/') (path req)
          <> "/"
          <> BS.dropWhile (== '/') suffix
    }

searchFor :: Manager -> String -> String -> IO [Result]
searchFor manager base query = do
  baseReq <- parseRequest base
  let req = appendPath (appendPath baseReq "search") (urlEncode False $ BS.pack query)
  res <- httpLbs req manager

  unless (responseStatus res == status200) $ fail $ "Status code " ++ show (responseStatus res)

  case decode $ responseBody res of
    Just r -> pure r
    Nothing -> fail "Invalid response"

fetch :: Manager -> String -> Hash -> IO LBS.ByteString
fetch manager base package = do
  baseReq <- parseRequest base
  let req = appendPath (appendPath baseReq "fetch") $ BS.pack $ encodeHex $ innerHash package
  res <- httpLbs req manager

  unless (responseStatus res == status200) $ fail $ "Status code " ++ show (responseStatus res)
  pure $ responseBody res
