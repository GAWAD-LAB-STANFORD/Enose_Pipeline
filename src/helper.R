GetQDat = function(data_dir, expt){
  files = list.files(sprintf("%s/%s/BME", data_dir, expt))
  filesin = files[grepl("in.txt$", files)]
  filesout = files[grepl("out.txt$", files)]
  
  GetVialSampleBME = function(fn){
    
    vs1 = gsub("^EVA_[0-9-]+_[0-9]*_", "", fn)
    vs2 = gsub("_BME[0-9a-z]+.txt$", "", vs1)
    if (grepl("vial", vs2)) {
      return (unlist(strsplit(vs2, "_")))
    } else {
      return (c("on_time", "on_time"))
    }
  }
  
  ix = 0
  datin = list()
  for(i in 1:length(filesin)){
    ix = ix + 1
    fnin = sprintf("%s/%s/BME/%s", data_dir, expt, filesin[i])
    din = read.table(fnin, stringsAsFactors = F, skip=1, sep="\t", header=T)
    vv = GetVialSampleBME(filesin[i])
    colnames(din) = c("Time", "temp", "pres", "RH", "c_vol", "Res", "h_temp", "h_time")
    din = within(din, {
      time = Time - min(Time)
      grp = substr(filesin[i], 16, 21)
      vial = vv[1]
      sample = vv[2]
      env = "in"
    })
    datin[[i]] = din
  }
  ix = 0
  datout = list()
  if (length(filesout)>0){
    for(i in 1:length(filesout)){
      ix = ix + 1
      fnout = sprintf("%s/%s/BME/%s", data_dir, expt, filesout[i])
      if (!file.exists(fnout)) {next}
      dout = read.table(fnout, stringsAsFactors = F, skip=1, sep="\t", header=T)
      vv = GetVialSampleBME(filesout[i])
      colnames(dout) = c("Time", "temp", "pres", "RH", "c_vol", "Res", "h_temp", "h_time")
      dout = within(dout, {
        time = Time - min(Time)
        grp = substr(filesout[i], 16, 21)
        vial = vv[1]
        sample = vv[2]
        env = "out"
      })
      datout[[i]] = dout
    }
  }
  
  qdat = rbind(do.call(rbind, datin), do.call(rbind, datout))
  qdat = qdat %>% filter(vial != "on_time")
  qdat = within(qdat, {
    vial = as.factor(vial)
    env = as.factor(env)
    grp = as.integer(grp)
  })
  qdat
}

GetFeats = function(fn, sniff_cutoff=2, expt=NA, parts=NA){
  featsw = read.csv(file= fn,
                    stringsAsFactors = F)
  if (!is.na(parts)) {
    featsw = featsw %>% filter(grp %in% parts$grp)
  }
  if (is.na(expt)){
    sample = read.csv(sprintf("Dev/Enose/IBM/%s", sample_sheet), stringsAsFactors = F, header=F)
  } else {
    sample = read.csv(sprintf("Data/Enose/%s/%s", expt, sample_sheet), stringsAsFactors = F, header=F)
  }
  
  colnames(sample) = c("vial", "sample")
  sample$vial = paste("vial", sample$vial, sep="")
  feats = featsw %>% inner_join(sample, by="vial") 
  
  ######## Remove NAs ..check later why we have them in the first place
  rem = which(apply(feats, 1, function(x) any(is.na(x))))
  if (length(rem) > 0){
    feats = feats[-rem,]
  }
  
  
  ## Remove sniffs 1 and 2
  feats = feats %>% filter(sniff > sniff_cutoff)
  feats
}

GetRRLDADir = function(feats){
  pi = feats %>% group_by(sample) %>% dplyr::summarise(n=n()) %>% mutate(pi = n/sum(n))
  rx = paste(sensors, collapse="|")
  GetCentroids = function(d){
    d1 = d[, grepl(rx, colnames(feats))]
    cent = matrix(colMeans(d1), nrow=1)
    cent = data.frame(cent)
    cent
  }
  M = feats %>% group_by(sample) %>% do(GetCentroids(.)) %>% as.data.frame()
  B = cov(M[, -1])
  feats = as.data.frame(feats)
  Ws = lapply(1:nrow(pi), function(i) 
  {s=pi$sample[i]; pi$pi[i]*cov(feats[feats$sample==s, grepl(rx, colnames(feats))])})
  W = Reduce('+', Ws)
  
  # A space directions
  Winv = solve(W)
  dec = svd(Winv %*% B)
  A = dec$v
  A
}
############ Logistic regression ################
LRPerformance = function(train, test, niter=100){
  
  auc = vector()
  acc = vector()
  for(j in 1:niter){
    ix_ = sample(1:nrow(train), replace = T)
    if (niter > 1){
      train_ = train[ix_,]
    } else {
      train_ = train
    }
    
    wt = table(train_$label)
    wt = max(wt)/wt
    wts = sapply(train_$label, function(l) wt[l])
    fit = glm(label ~ ., family="binomial", data = train_, weights=wts)
    p = predict(fit, test, type="response")
    pred <- prediction(p, test$label)
    auc_ROCR <- performance(pred, measure = "auc")
    auc[j] <- auc_ROCR@y.values[[1]]
    p1 = ifelse(p > 0.5, levels(test$label)[2], levels(test$label)[1])
    acc[j] = sum(p1==test$label)/nrow(test)
  }
  list(auc = mean(auc, na.rm=T), acc = mean(acc, na.rm=T))
}

############ Multinomial Logistic regression #####
MLRPerformance = function(train, test, niter=100){
  
  acc = vector()
  for(j in 1:niter){
    print(j)
    ix_ = sample(1:nrow(train), replace = T)
    if (niter > 1){
      train_ = train[ix_,]
    } else {
      train_ = train
    }
    wt = table(train_$label)
    wt = max(wt)/wt
    wts = sapply(train_$label, function(l) wt[l])
    fit = multinom(label ~ ., data=train_, weights=wts, trace=F)
    p = predict(fit, test, "probs")
    pred = apply(p, 1, function(x) colnames(p)[which.max(x)])
    acc[j] = sum(test$label==pred)/nrow(test)
    conf = table(truth=test$label, pred=p[,1])
  }
  list(acc=mean(acc, na.rm=T), conf=conf)
}

######### Penalized logistic regression ############
LRPenPerformance = function(train, test, niter=100, alfa=1){
  
  auc = vector()
  for(j in 1:niter){
    ix_ = sample(1:nrow(train), replace = T)
    if (niter > 1){
      train_ = train[ix_,]
    } else {
      train_ = train
    }
    
    wt = table(train_$label)
    wt = max(wt)/wt
    wts = sapply(train_$label, function(l) wt[l])
    x = as.matrix(train_[, grepl(rx, colnames(train_))])
    y = train_$label
    xtest = as.matrix(test[, grepl(rx, colnames(train_))])
    if (alfa > 0 & alfa < 1) {
      # E-net
      enet_model <- train(label ~ ., data = train_,
                          method = "glmnet",
                          trControl = trainControl(## 10-fold CV
                            method = "repeatedcv",
                            number = 10),
                          preProc = c("center", "scale"),
                          tuneLength = 10,
                          metric = "Accuracy")
      optimal_alpha = enet_model$bestTune$alpha
      optimal_lambda = enet_model$bestTune$lambda
      fit = glmnet(x, y, family = "binomial", lambda = optimal_lambda, alpha = optimal_alpha,
                   weights=wts)
      p = predict(fit, xtest, type="response")
    } else{
      fit = cv.glmnet(x, y, family="binomial", alpha = alfa)
      p = predict(fit, xtest, s = fit$lambda.1se, type="response")
    }
    
    pred <- prediction(p, test$label)
    auc_ROCR <- performance(pred, measure = "auc")
    auc[j] <- auc_ROCR@y.values[[1]]
  }
  mean(auc, na.rm=T)
}

MLRPenPerformance = function(train, test, niter=100, alfa=1){
  
  acc = vector()
  for(j in 1:niter){
    ix_ = sample(1:nrow(train), replace = T)
    if (niter > 1) {
      train_ = train[ix_,]
    } else {
      train_ = train
    }
    
    wt = table(train_$label)
    wt = max(wt)/wt
    wts = sapply(train_$label, function(l) wt[l])
    x = as.matrix(train_[, grepl(rx, colnames(train_))])
    y = train_$label
    xtest = as.matrix(test[, grepl(rx, colnames(train_))])
    if (alfa > 0 & alfa < 1) {
      # E-net
      enet_model <- train(label ~ ., data = train_,
                          method = "glmnet",
                          family = "multinomial",
                          trControl = trainControl(## 10-fold CV
                            method = "repeatedcv",
                            number = 10),
                          preProc = c("center", "scale"),
                          tuneLength = 10,
                          metric = "Accuracy")
      optimal_alpha = enet_model$bestTune$alpha
      optimal_lambda = enet_model$bestTune$lambda
      fit = glmnet(x, y, family = "multinomial", lambda = optimal_lambda, alpha = optimal_alpha,
                   weights = wts, type.multinomial="grouped", type.measure = "class")
      p = predict(fit, xtest, type="class")
    } else{
      fit = cv.glmnet(x, y, family="multinomial", alpha = alfa, 
                      weights=wts, type.multinomial="grouped", type.measure = "class")
      
      p = predict(fit, newx = xtest, s = "lambda.1se", type = "class")
    }
    
    acc[j] = sum(test$label==p)/nrow(test)
    conf = table(truth=test$label, pred=p[,1])
  
  }
  list(acc=mean(acc, na.rm=T), conf=conf)
}

########### xgboost ######################

XGBoostPerformance = function(train, test, niter=100){
  
  wt = table(train$label)
  #wt = max(wt)/wt
  #wts = sapply(train$label, function(l) wt[l])
  grid_default <- expand.grid(
     nrounds = 100,
     max_depth = 6,
     eta = 0.3,
     gamma = 0,
     colsample_bytree = 1,
     min_child_weight = 1,
     subsample = 1
   )
  nrounds = 1000
  tune_grid <- expand.grid(
    nrounds = seq(from = 100, to = nrounds, by = 50),
    eta = c(0.025, 0.05, 0.1, 0.3),
    max_depth = c(2, 3, 4, 5, 6, 7, 8),
    gamma = 0,
    colsample_bytree = 1,
    min_child_weight = 1,
    subsample = 1
  )
  tune1 <- train(
    label ~., data = train, method = "xgbTree",
    trControl = trainControl("cv", number = 3),
    scale_pos_weight = max(wt)/min(wt),
    objective='binary:logistic',
    tuneGrid = tune_grid
  )
  #ggplot(tune1)
  #tune1$bestTune
  tune_grid2 <- expand.grid(
    nrounds = seq(from = 50, to = nrounds, by = 50),
    eta = tune1$bestTune$eta,
    max_depth = ifelse(tune1$bestTune$max_depth == 2,
                       c(tune1$bestTune$max_depth:4),
                       tune1$bestTune$max_depth - 1:tune1$bestTune$max_depth + 1),
    gamma = 0,
    colsample_bytree = 1,
    min_child_weight = c(1, 2, 3),
    subsample = 1
  )
  tune2 <- train(
    label ~., data = train, method = "xgbTree",
    trControl = trainControl("cv", number = 5),
    scale_pos_weight = max(wt)/min(wt),
    objective='binary:logistic',
    tuneGrid = tune_grid2
  )
  #ggplot(tune2)
  #tune2$bestTune
  tune_grid3 <- expand.grid(
    nrounds = seq(from = 50, to = nrounds, by = 50),
    eta = tune1$bestTune$eta,
    max_depth = tune2$bestTune$max_depth,
    gamma = 0,
    colsample_bytree = c(0.4, 0.6, 0.8, 1.0),
    min_child_weight = tune2$bestTune$min_child_weight,
    subsample = c(0.5, 0.75, 1.0)
  )
  tune3 <- train(
    label ~., data = train, method = "xgbTree",
    trControl = trainControl("cv", number = 5),
    scale_pos_weight = max(wt)/min(wt),
    objective='binary:logistic',
    tuneGrid = tune_grid3
  )
  #tune3$bestTune
  tune_grid4 <- expand.grid(
    nrounds = seq(from = 50, to = nrounds, by = 50),
    eta = tune1$bestTune$eta,
    max_depth = tune2$bestTune$max_depth,
    gamma = c(0, 0.05, 0.1, 0.5, 0.7, 0.9, 1.0),
    colsample_bytree = tune3$bestTune$colsample_bytree,
    min_child_weight = tune2$bestTune$min_child_weight,
    subsample = tune3$bestTune$subsample
    #scale_pos_weight = c(1, 2, 3, 4, 5)
  )
  tune4 <- train(
    label ~., data = train, method = "xgbTree",
    trControl = trainControl("cv", number = 5),
    scale_pos_weight = max(wt)/min(wt),
    objective='binary:logistic',
    tuneGrid = tune_grid4
  )
  tune_grid5 <- expand.grid(
    nrounds = seq(from = 100, to = 10000, by = 100),
    eta = c(0.01, 0.015, 0.025, 0.05, 0.1),
    max_depth = tune2$bestTune$max_depth,
    gamma = tune4$bestTune$gamma,
    colsample_bytree = tune3$bestTune$colsample_bytree,
    min_child_weight = tune2$bestTune$min_child_weight,
    subsample = tune3$bestTune$subsample
  )
  tune5 <- train(
    label ~., data = train, method = "xgbTree",
    trControl = trainControl("cv", number = 5),
    scale_pos_weight = max(wt)/min(wt),
    objective='binary:logistic',
    tuneGrid = tune_grid5
  )
  final_grid <- expand.grid(
    nrounds = tune5$bestTune$nrounds,
    eta = tune5$bestTune$eta,
    max_depth = tune5$bestTune$max_depth,
    gamma = tune5$bestTune$gamma,
    colsample_bytree = tune5$bestTune$colsample_bytree,
    min_child_weight = tune5$bestTune$min_child_weight,
    subsample = tune5$bestTune$subsample
  )
  
  train_control <- caret::trainControl(
    method = "none",
    verboseIter = FALSE, # no training log
    allowParallel = TRUE # FALSE for reproducible results 
  )
  model <- train(
    label ~., data = train, method = "xgbTree",
    trControl = train_control,
    scale_pos_weight = max(wt)/min(wt),
    objective='binary:logistic',
    tuneGrid = grid_default)
    
  
  p = predict(model ,test, type="prob")
  p1 = predict(model ,test)
  sum(p1==test$label)/length(p1)
  pred = prediction(p[,2], test$label)
  test$hit = (test$label==p1)
  auc_ROCR <- performance(pred, measure = "auc")
  rocurve = performance(pred, "tpr", "fpr")
  prcurve = performance(pred, "prec", "rec")
  auc_ROCR@y.values[[1]]
  unlist(rocurve@y.values)[which.min(abs(unlist(rocurve@x.values) - 0.05))]
  df = data.frame(fpr = unlist(rocurve@x.values), tpr = unlist(rocurve@y.values),
                  auroc = auc_ROCR@y.values[[1]])
  write.csv(df, file=sprintf("Dev/Enose/src/auroc1006_%s.csv", paste(levels(test$label), collapse="_")))
  save(model, file="Dev/Enose/models/Plasma_hibac_1006_0915_0914.RData")
}
FitSpline = function(d){
  
  if (d$V[1]==100){
    knots = quantile(d$time, probs = c(0.01, 0.02, 0.3))
  } else {
    knots = quantile(d$time, probs = c(0.1, 0.5, 0.9))
  }
  f = lm(imputed_feat ~ ns(time, knots=knots), data = d)
  #predict(f)
  fc = coefficients(f)   #[-1]
  d1 = data.frame(matrix(fc, nrow=1))
  d1$toprune = d$toprune[1]
  d1$date = d$date[1]
  d1
}
FitVAR = function(d, coef=T){
  d1 = data.frame(y = d$normres_i[2:nrow(d)],
                  y_1 = d$normres_i[1:(nrow(d)-1)],
                  cvt = d$c_vol[2:nrow(d)])
  f = glmnet(y~., data=d1)
  if (coef){
    fc = coefficients(f)
    d2 = data.frame(matrix(fc, nrow=1))
    d2$toprune = d$toprune[1]
    d2$date = d$date[1]
    
  } else{
    d2 = d
    d2$fit = c(d$normres_i[1],predict(f))
  }
  d2
}
Impute = function(d){
  # Impute the normres values of the pruned sniffs with mean values
  if (!any(d$toprune)) {
    d$imputed_feat = d %>% pull(get(var_to_featurise))
    return (d)
  }
  d1 = d %>% filter(!toprune)
  # rescale time
  d1 = d1 %>% group_by(sniffid) %>% mutate(timei = 1:n())
  d1w = dcast(d1, grp+vial+sensor+sniff~timei, value.var = var_to_featurise)
  meanval = colMeans(subset(d1w, select=-c(grp, vial, sensor, sniff)), na.rm=T)
  d2 = d %>% group_by(grp, vial ,sensor, sniff) %>% 
    mutate(imputed_feat = ifelse(toprune, meanval, get(var_to_featurise)))
  d2
}
################33 Random Forest
RFPerformance = function(train, test, niter=100){
  mtrydef = sqrt(ncol(train)-1)
  model = randomForest(label~., train, ntree=1000, mtry=mtrydef)
  ntree = 1000
  ctrl = trainControl(method="cv", number=10)
  grid_rf = expand.grid(mtry=1:15)
  rf1 = train(label~., data = train, method = "rf", 
              metric = "Accuracy", trControl = ctrl, tuneGrid = grid_rf,
              classwt = c(1,5))
  grid_final = expand.grid(mtry = rf1$bestTune$mtry)
  tr_control = trainControl(
    method = "none",
    verboseIter = FALSE, # no training log
    allowParallel = TRUE # FALSE for reproducible results 
  )
  model = train(
    label ~., data = train, method = "rf",
    trControl = train_control,
    tuneGrid = grid_final,
    ntree=1000,
    classwt = c(1,2)
  )
  
  p = predict(model ,test, type="prob")
  p1 = predict(model ,test)
  sum(p1==test$label)/length(p1)
  pred = prediction(p[,2], test$label)
  test$hit = (test$label==p1)
  auc_ROCR <- performance(pred, measure = "auc")
  rocurve = performance(pred, "tpr", "fpr")
  auc_ROCR@y.values[[1]]
  
  df = data.frame(fpr = unlist(rocurve@x.values),
                  tpr = unlist(rocurve@y.values),
                  auroc = auc_ROCR@y.values[[1]])
  write.csv(df, file=sprintf("Dev/Enose/src/auroc1006_%s.csv", paste(levels(test$label), collapse="_")))
}  

GetCVol = function(v, g, t){
  q = qdat %>% filter(vial==v[1], grp==g[1], env=="in")
  f = loess(c_vol ~ time, data=q)
  predict(f, t)
}
