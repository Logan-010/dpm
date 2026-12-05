{-# LANGUAGE DuplicateRecordFields #-}

module Data.Args
  ( Arg (..),
    Value (..),
    ValueCallback (..),
    Parser,
    ParseResult (..),
    newParser,
    newSubcommand,
    parse,
  )
where

import Data.List (find)

newtype Arg
  = Arg [String]
  deriving (Show, Eq)

data Value
  = String String
  | Integer Integer
  | Bool Bool
  | Decimal Double
  deriving (Show, Eq)

newtype ValueCallback = ValueCallback (String -> Either String Value)

data Parser = Parser
  { name :: String,
    args :: [(Arg, Maybe ValueCallback)],
    subcommands :: [Parser]
  }

data ParseResult = ParseResult
  { args :: [(Arg, Value)],
    positional :: [String],
    subcommands :: [(String, ParseResult)]
  }
  deriving (Show, Eq)

newParser :: [(Arg, Maybe ValueCallback)] -> [Parser] -> Parser
newParser = newSubcommand "__ROOT__"

newSubcommand :: String -> [(Arg, Maybe ValueCallback)] -> [Parser] -> Parser
newSubcommand commandName args subcommands
  | null commandName = error "Empty subcommand name"
  | any (null . innerArg) args = error "Arg has no names"
  | any (any null . innerArg) args = error "Empty arg name"
  | hasDupes $ concatMap innerArg args = error "Duplicate arg names"
  | hasDupes $ map name subcommands = error "Duplicate subcommand names"
  | hasDupes $ concatMap innerArg args ++ map name subcommands = error "Arg and subcommand share a duplicate name"
  | otherwise = Parser commandName args subcommands
  where
    innerArg (Arg s, _) = s

    duplicates [] = []
    duplicates (x : xs)
      | x `elem` xs = x : duplicates (filter (/= x) xs)
      | otherwise = duplicates xs

    hasDupes = not . null . duplicates

parse :: Parser -> [String] -> Either String ParseResult
parse Parser {args = argSpecs, subcommands = commands} =
  parse' (ParseResult [] [] [])
  where
    finish (ParseResult as ps ss) = ParseResult (reverse as) (reverse ps) ss

    parse' :: ParseResult -> [String] -> Either String ParseResult
    parse' result@(ParseResult as ps ss) values = case values of
      [] -> Right (finish result)
      "--" : rest -> Right (ParseResult (reverse as) (reverse ps ++ rest) ss)
      h : t -> case find (\(Arg aliases, _) -> h `elem` aliases) argSpecs of
        Just (arg, Just (ValueCallback callback)) -> case t of
          value : rest -> do
            parsed <- callback value
            parse' (ParseResult ((arg, parsed) : as) ps ss) rest
          [] -> Left ("Missing arg value: " ++ h)
        Just (arg, Nothing) ->
          parse' (ParseResult ((arg, Bool True) : as) ps ss) t
        Nothing -> case find (\Parser {name} -> h == name) commands of
          Just command -> do
            parsed <- parse command t
            Right (finish (ParseResult as ps ((h, parsed) : ss)))
          Nothing -> parse' (ParseResult as (h : ps) ss) t
