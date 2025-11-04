/*
COVID-19 Data Exploration

This project analyzes global COVID-19 data to explore infection rates, death percentages, and vaccination progress across countries and continents.
It uses SQL techniques such as joins, CTEs, temp tables, window functions, and views to uncover insights and prepare data for visualization.

Skills used: Joins, CTEs, Temp Tables, Window Functions, Aggregate Functions, Views, Converting Data Types 

Database: Microsoft SQL Server

Link to dataset: https://ourworldindata.org/covid-deaths
COVID-19 deaths: https://github.com/deborah-shaw/COVID-19-Analysis-Project/blob/main/CovidDeaths.xlsx
COVID-19 vaccinations: https://github.com/deborah-shaw/COVID-19-Analysis-Project/blob/main/CovidVaccinations.xlsx
*/

-- Confirm datasets were properly imported
SELECT *
FROM CovidAnalysis..CovidDeaths
WHERE continent is NOT NULL
ORDER BY location, date;

SELECT *
FROM CovidAnalysis..CovidVaccinations
WHERE continent is NOT NULL
ORDER BY location, date;


-- Select the data that will be used for analysis
SELECT location, date, total_cases, new_cases, total_deaths, population
FROM CovidAnalysis..CovidDeaths
WHERE continent is NOT NULL
ORDER BY location, date;


-- Compare total deaths vs total cases in the United States
-- Calculate the likelihood of death if someone contracts COVID-19
SELECT
	location,
	date,
	total_deaths,
	total_cases,
	(CAST(total_deaths AS INT) * 100.0 / total_cases) AS death_percentage
FROM CovidAnalysis..CovidDeaths
WHERE location LIKE '%states%' 
	AND continent IS NOT NULL
ORDER BY location, date;


-- Compare total cases vs population globally
-- Calculate the percentage of the population that got infected with COVID-19
SELECT
	location,
	date,
	total_cases,
	population,
	(total_cases * 100.0 / population) AS infected_percentage
FROM CovidAnalysis..CovidDeaths
WHERE continent IS NOT NULL
ORDER BY location, date;


-- Countries with the highest infection rate compared to population
SELECT
	location,
	population,
	MAX(total_cases) AS highest_infection_count,
	MAX(total_cases * 100.0 / population) AS infected_percentage
FROM CovidAnalysis..CovidDeaths
WHERE continent IS NOT NULL
GROUP BY location, population
ORDER BY infected_percentage DESC;


-- Countries with the highest total COVID-19 death count
SELECT
	location,
	MAX(cast(total_deaths AS int)) AS total_death_count
FROM CovidAnalysis..CovidDeaths
WHERE continent is NOT NULL
GROUP BY location
ORDER BY total_death_count DESC;


-- Summarize COVID-19 deaths per continent
-- Show continents with the highest total COVID-19 death count
SELECT
	continent,
	MAX(cast(total_deaths AS int)) AS total_death_count
FROM CovidAnalysis..CovidDeaths
WHERE continent is NOT NULL
GROUP BY continent
ORDER BY total_death_count DESC;


-- Global COVID-19 numbers: total cases, total deaths, and death percentage
SELECT
	SUM(new_cases) AS total_cases,
	SUM(CAST(new_deaths AS INT)) AS total_deaths,
	SUM(CAST(new_deaths AS INT)) * 100.0 / SUM(new_cases) AS death_percentage
FROM CovidAnalysis..CovidDeaths
WHERE continent IS NOT NULL


-- Global COVID-19 numbers per day: total cases, total deaths, and death percentage
SELECT
	date,
	SUM(new_cases) AS total_cases,
	SUM(CAST(new_deaths AS INT)) AS total_deaths,
	SUM(CAST(new_deaths AS INT)) * 100.0 / SUM(new_cases) AS death_percentage
FROM CovidAnalysis..CovidDeaths
WHERE continent IS NOT NULL
GROUP BY date
ORDER BY date;


-- Total Population vs Vaccinations
-- Compare total population vs new COVID-19 vaccinations per location and date
SELECT
	dea.continent,
	dea.location,
	dea.date,
	vac.new_vaccinations,
	dea.population,
	CONVERT(INT, vac.new_vaccinations) * 100.0 / dea.population AS vaccination_percentage
FROM CovidAnalysis..CovidDeaths AS dea
JOIN CovidAnalysis..CovidVaccinations AS vac
	ON dea.location = vac.location
	and dea.date = vac.date
WHERE dea.continent IS NOT NULL
ORDER BY dea.location, dea.date;


-- Calcualte rolling total of COVID-19 vaccinations per location over time
SELECT
	dea.continent,
	dea.location,
	dea.date,
	dea.population,
	vac.new_vaccinations, 
	SUM(CONVERT(INT, vac.new_vaccinations)) 
		OVER(PARTITION BY dea.location ORDER BY dea.location, dea.date) AS rolling_total_vaccinated
FROM CovidAnalysis..CovidDeaths AS dea
JOIN CovidAnalysis..CovidVaccinations AS vac
	ON dea.location = vac.location
	and dea.date = vac.date
WHERE dea.continent IS NOT NULL
ORDER BY dea.location, dea.date;


-- Use CTE to calculate rolling total of COVID-19 vaccinations per location
WITH PopvsVac (continent, location, date, population, new_vaccinations, rolling_total_vaccinated) AS
(
	SELECT
		dea.continent,
		dea.location,
		dea.date,
		dea.population,
		vac.new_vaccinations,
		SUM(CONVERT(INT, vac.new_vaccinations)) 
			OVER(PARTITION BY dea.location ORDER BY dea.location, dea.date) AS rolling_total_vaccinated
	FROM CovidAnalysis..CovidDeaths AS dea
	JOIN CovidAnalysis..CovidVaccinations AS vac
		ON dea.location = vac.location
		AND dea.date = vac.date
	WHERE dea.continent IS NOT NULL
)
SELECT *, (rolling_total_vaccinated * 100.0 / population) AS rolling_vaccination_percentage
FROM PopvsVac
ORDER BY location, date;


-- Use Temp Table to perform previous query (calculate rolling total of COVID-19 vaccinations per location)
DROP TABLE IF EXISTS #PercentPopulationVaccinated;
CREATE TABLE #PercentPopulationVaccinated
(
	continent nvarchar(255),
	location nvarchar(255),
	date datetime,
	population numeric,
	new_vaccinations numeric,
	rolling_total_vaccinated numeric
);
INSERT INTO #PercentPopulationVaccinated
SELECT
	dea.continent,
	dea.location,
	dea.date,
	dea.population,
	vac.new_vaccinations,
	SUM(CONVERT(INT, vac.new_vaccinations)) 
		OVER(PARTITION BY dea.location ORDER BY dea.location, dea.date) AS rolling_total_vaccinated
FROM CovidAnalysis..CovidDeaths AS dea
JOIN CovidAnalysis..CovidVaccinations AS vac
	ON dea.location = vac.location
	AND dea.date = vac.date
WHERE dea.continent IS NOT NULL;

SELECT *, (rolling_total_vaccinated * 100.0 / population) AS rolling_vaccination_percentage
FROM #PercentPopulationVaccinated
ORDER BY location, date;


-- Create a view that stores rolling total of COVID-19 vaccinations per location for later visualizations
USE CovidAnalysis;
GO
CREATE VIEW PercentPopulationVaccinated AS 
SELECT
	dea.continent,
	dea.location,
	dea.date,
	dea.population,
	vac.new_vaccinations,
	SUM(CONVERT(INT, vac.new_vaccinations)) 
		OVER(PARTITION BY dea.location ORDER BY dea.location, dea.date) AS rolling_people_vaccinated
FROM CovidAnalysis..CovidDeaths AS dea
JOIN CovidAnalysis..CovidVaccinations AS vac
	ON dea.location = vac.location
	AND dea.date = vac.date
WHERE dea.continent IS NOT NULL;
GO


-- Confirm the View has been created
SELECT * FROM PercentPopulationVaccinated;
