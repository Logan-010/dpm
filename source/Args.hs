{-# LANGUAGE LambdaCase #-}

module Args (parse, helpStr, versionStr, Cli (..)) where

import Data.Args qualified as AG
import Data.Functor ((<&>))
import Data.Maybe (fromMaybe)

data Cli = Cli
  { help :: Bool,
    version :: Bool,
    config :: Maybe String
  }
  deriving (Show, Eq)

helpStr :: String
helpStr =
  unlines
    [ "Usage: dpmsrc [OPTIONS]",
      "",
      "Options:",
      "  -h, --help           Show this help message and exit",
      "  -v, --version        Show version information and exit",
      "  -c, --config <FILE>  Specify the configuration file"
    ]

versionStr :: String
versionStr = "dpmsrc 0.1.0.0"

parse :: [String] -> Either String Cli
parse s = AG.parse parser s <&> decodeResult
  where
    helpArg = ["-h", "--help"]
    versionArg = ["-v", "--version"]
    configArg = ["-c", "--config"]

    parser =
      AG.newParser
        [ (helpArg, Nothing),
          (versionArg, Nothing),
          (configArg, Just $ pure . AG.String)
        ]
        []

    decodeResult r =
      let help =
            fromMaybe False $
              lookup helpArg (AG.args r) >>= \case
                AG.Bool b -> pure b
                _ -> error "Invalid parser"
          version =
            fromMaybe False $
              lookup versionArg (AG.args r) >>= \case
                AG.Bool b -> pure b
                _ -> error "Invalid parser"
          config =
            lookup configArg (AG.args r) >>= \case
              AG.String b -> pure b
              _ -> error "Invalid parser"
       in Cli help version config
